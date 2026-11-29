{ config, pkgs, lib, inputs, vars, ... }:
let
  # ---- DMS greeter (primary) -------------------------------------------------
  #
  # The DMS lock screen as a greetd greeter, run in its own small Hyprland
  # instance. It copies DMS's settings, session (wallpaper) and matugen colours
  # from ~ at every greetd start (the module's preStart), so the login screen
  # follows the desktop's look as of the last boot.
  #
  # History: regreet (GTK4 under cage) was tried in 2026-04 and pulled in
  # 2026-06 -- its GPU renderer aborted on launch with the newer Mesa on this
  # RDNA4 card, greetd crash-looped it and the machine never reached a login.
  # So this greeter never gets the screen to itself: `greeterWithFallback`
  # drops to tuigreet the moment it fails, and the `tuigreet` specialisation
  # (a second GRUB entry) skips it entirely.
  dmsGreeter = config.programs.dms-greeter.enable;

  # dms-greeter prefers `start-hyprland` whenever it is on PATH, and greetd
  # sources /etc/profile before running the greeter, so the system one is
  # always found. That launcher is a crash watchdog that restarts Hyprland in
  # safe mode -- a crash would become a dead safe-mode screen instead of an
  # exit our fallback can see. Removing it from PATH would take the rest of
  # /run/current-system/sw/bin with it, so this shim shadows it instead: same
  # name, earlier on PATH, and it just execs Hyprland. dms-greeter execs the
  # compositor, so Hyprland's exit status is the one the wrapper sees.
  startHyprlandShim = pkgs.writeShellScriptBin "start-hyprland" ''
    [ "''${1-}" = "--" ] && shift   # dms-greeter calls `start-hyprland -- --config F`
    exec ${config.programs.hyprland.package}/bin/Hyprland "$@"
  '';

  # Passing a config replaces dms-greeter's built-in one, so its two lines
  # (the DMS_RUN_GREETER env and the hidden logo) are repeated here. Lua, since
  # Hyprland 0.57 reads nothing else. kb_layout matters: the default is US, and
  # a password with æ/ø/å or symbols would be typed wrong.
  # No monitor rule on purpose: the session pins a custom 5K@120 mode, which
  # goes out of range if the LG boots in Dual Mode (see lgFollowDualMode in
  # hyprland.nix). "preferred" always matches what the panel advertises.
  greeterHyprlandConfig = pkgs.writeText "dms-greeter-hyprland.lua" ''
    hl.env("DMS_RUN_GREETER", "1")

    hl.config({
      misc = {
        disable_hyprland_logo = true,
        -- Running without start-hyprland is deliberate (see startHyprlandShim);
        -- without this Hyprland puts a "started without start-hyprland" error
        -- on the login screen.
        disable_watchdog_warning = true,
      },
      input = {
        kb_layout = "dk",
      },
    })
  '';

  # Mirrors the greeter module's own (internal) `greeterCommand`, which cannot
  # be referenced from here. Keep the arguments in step with
  # distro/nix/greeter.nix in the dux-greeter input if it changes.
  dmsGreeterCmd = lib.escapeShellArgs [
    "${config.programs.dms-greeter.package}/bin/dms-greeter"
    "--cache-dir" "/var/lib/dms-greeter"
    "--command" "hyprland"
    "-C" "${greeterHyprlandConfig}"
  ];

  # A failure is either a non-zero exit (Hyprland crashed), or a clean exit
  # that no session followed: if Quickshell dies inside a healthy Hyprland,
  # the greeter's start hook runs `hyprctl dispatch exit` and everything
  # returns 0 -- exactly as it does after a real login. The two are told apart
  # by what happens next. After a login greetd starts the session and this
  # script is not run again until logout; after a crash greetd restarts the
  # greeter straight away. So a clean exit leaves a timestamp, and being
  # started again within 20 s of one means no session ran in between.
  # (A first version guessed from how long the greeter had been up: a real
  # login took 10 s, tripped the guess, and tuigreet appeared over the
  # session that was starting.)
  # Logging out within 20 s of logging in also lands on tuigreet, once.
  greeterWithFallback = pkgs.writeShellScript "greeter-with-fallback" ''
    export PATH=${lib.makeBinPath [ startHyprlandShim ]}:$PATH:${lib.makeBinPath [ pkgs.glib ]}

    # Bibata, as in the session (theme/theming.nix). The greeter only sets a
    # cursor from DMS's cursorSettings, which we leave unset, so without this
    # it falls back to the default theme.
    export XCURSOR_THEME=Bibata-Modern-Classic XCURSOR_SIZE=28
    export XCURSOR_PATH=${pkgs.bibata-cursors}/share/icons''${XCURSOR_PATH:+:$XCURSOR_PATH}

    stamp=/var/lib/dms-greeter/.last-clean-exit
    last=$(cat "$stamp" 2>/dev/null || echo 0)
    if (( $(date +%s) - last < 20 )); then
      rm -f "$stamp"
      echo "dms-greeter exited cleanly and no session followed; assuming its UI crashed" >&2
    elif ${dmsGreeterCmd}; then
      date +%s > "$stamp"
      exit 0
    else
      echo "dms-greeter failed (exit $?); see journalctl -t dms-greeter/hyprland" >&2
    fi
    echo "falling back to tuigreet" >&2
    exec ${tuigreetCmd}
  '';

  # ---- tuigreet (fallback) ---------------------------------------------------
  tuigreet = "${pkgs.tuigreet}/bin/tuigreet";

  # tuigreet only accepts the 16 named ANSI colours (not hex). Those 16 slots
  # are themed to One Dark Pro via the vt.default_* kernel params in the host
  # config, so the names below resolve to the soft One Dark tones:
  #   gray=#abb2bf (fg), darkgray=#5c6370 (subtle), blue=#61afef, cyan=#56b6c2.
  # Keep it restrained — a faint border with blue/cyan accents, no clashing
  # bright primaries — so it reads as a themed login, not a mainframe terminal.
  theme = lib.concatStringsSep ";" [
    "container=black"   # box background -> #111111
    "border=darkgray"   # faint frame    -> #5c6370
    "title=blue"
    "greet=blue"
    "time=darkgray"     # de-emphasised clock
    "prompt=cyan"
    "input=gray"        # typed text in the One Dark fg
    "text=gray"
    "action=cyan"       # F-key action hints
    "button=blue"       # highlighted selection
  ];

  tuigreetCmd = lib.concatStringsSep " " [
    tuigreet
    "--time --time-format '%a %d %b  %H:%M'"
    "--greeting 'Welcome back, Stefan'"
    "--asterisks"                 # mask the password with * instead of hiding it
    "--user-menu"                 # pick the user from a list instead of typing it
    "--remember --remember-session"
    "--window-padding 4"          # breathing room from the screen edges
    "--container-padding 6"
    "--prompt-padding 1"
    "--theme '${theme}'"
    "--power-shutdown 'systemctl poweroff'"
    "--power-reboot 'systemctl reboot'"
    # Read the installed wayland session files and launch the selected one via
    # its own Exec line — this picks up the UWSM-managed Hyprland entry
    # ("uwsm start -e -D Hyprland hyprland.desktop"), which is how this system
    # is configured to start Hyprland (withUWSM = true).
    "--sessions /run/current-system/sw/share/wayland-sessions"
  ];
in
{
  imports = [ inputs.dank-greeter.nixosModules.default ];

  # Set to false to go back to plain tuigreet for good.
  programs.dms-greeter = {
    enable = true;
    compositor.name = "hyprland";
    configHome = "/home/${vars.user}";
  };

  services.greetd = {
    enable = true;
    settings = {
      default_session = {
        command = if dmsGreeter then "${greeterWithFallback}" else tuigreetCmd;
        user = "greeter";
      };
    };
  };

  # Backup login without a rebuild: GRUB lists this as a second entry,
  # "NixOS ... (tuigreet)". Same kernel and initrd as the main entry, so it
  # costs no /boot space (install-grub stores those by store hash).
  specialisation.tuigreet.configuration = {
    system.nixos.tags = [ "tuigreet" ];
    programs.dms-greeter.enable = lib.mkForce false;
  };

  # this is a life saver.
  # literally no documentation about this anywhere.
  # might be good to write about this...
  # https://www.reddit.com/r/NixOS/comments/u0cdpi/tuigreet_with_xmonad_how/
  # Still needed with the DMS greeter: tuigreet is its fallback and reads the
  # TTY from this same service.
  systemd.services.greetd.serviceConfig = {
    Type = "idle";
    StandardInput = "tty";
    StandardOutput = "tty";
    StandardError = "journal"; # Without this errors will spam on screen
    # Without these bootlogs will spam on screen
    TTYReset = true;
    TTYVHangup = true;
    TTYVTDisallocate = true;
  };
}
