{ config, lib, pkgs, vars, inputs, ... }:

{
  # Home Manager configuration that works on both platforms
  home = {
    username = vars.user;
    homeDirectory = if pkgs.stdenv.isDarwin
      then "/Users/${vars.user}"
      else "/home/${vars.user}";
    stateVersion = "23.11";

    # We intentionally run home-manager `master` with `nixos-unstable` (the correct
    # pairing). master labels itself a release ahead of nixpkgs (e.g. 26.11 vs 26.05),
    # which trips a benign version-mismatch warning. Silence it — it's expected skew.
    enableNixpkgsReleaseCheck = false;
  };

  # Enable XDG base directories (cross-platform)
  xdg.enable = true;

  # Redirect apps to XDG paths
  home.sessionVariables = {
    # History files
    LESSHISTFILE = "${config.xdg.stateHome}/lesshst";
    NODE_REPL_HISTORY = "${config.xdg.stateHome}/node_repl_history";
    PYTHON_HISTORY = "${config.xdg.stateHome}/python_history";

    # Development tools
    CARGO_HOME = "${config.xdg.dataHome}/cargo";
    RUSTUP_HOME = "${config.xdg.dataHome}/rustup";
    GOPATH = "${config.xdg.dataHome}/go";
    GOMODCACHE = "${config.xdg.cacheHome}/go/mod";
    DOTNET_CLI_HOME = "${config.xdg.dataHome}/dotnet";
    NUGET_PACKAGES = "${config.xdg.cacheHome}/NuGetPackages";

    # npm
    NPM_CONFIG_CACHE = "${config.xdg.cacheHome}/npm";
    NPM_CONFIG_PREFIX = "${config.xdg.dataHome}/npm";
  };

  # ai-kit is a separate checkout (see modules/shared/pi.nix); its herdr helpers
  # go on PATH on both hosts. A missing directory on PATH is harmless.
  home.sessionPath = [ "$HOME/Dev/ai-kit/herdr/bin" ];

  # Import shared home modules
  imports = [
    ../modules/shared/default.nix
    ../theme/theming.nix
    inputs.nix-index-database.homeModules.nix-index
  ];

  # Prebuilt nix-index database (flake input, refreshed by `nixup`). Gives zsh a
  # command-not-found handler that names the package providing a missing
  # command, `nix-locate` for "which package ships this file", and comma:
  # `, cowsay hi` runs a program without installing it.
  programs.nix-index.enable = true;  # zsh integration follows programs.zsh
  programs.nix-index-database.comma.enable = true;

  # Cross-platform home packages
  home.packages = with pkgs; [
    # Development tools
    gopls         # Go language server

    # Modern CLI tools
    zoxide        # Smarter cd command (learns your habits)
    jq            # JSON processor (used by herdr-sessionizer to parse herdr's CLI output)
    # delta installed via programs.delta.enable (modules/shared/git.nix)

    # System utilities
    # curl + btop provided system-wide via modules/shared/system.nix
    gum           # Glamorous shell scripts
    age           # File encryption (age / age-keygen)

    # AI tools
    pi-coding-agent  # pi (pi.dev) coding agent harness

    # herdr (agent multiplexer) and its desktop app are installed per host:
    # NixOS from nixpkgs (hosts/nixos-desktop, modules/nixos/apps.nix), macOS
    # from Homebrew (hosts/macbook: herdr brew, herdr-app cask) plus nixpkgs'
    # herdr-core, the app's backend, which Homebrew does not package.

  ];

  # Cross-platform scripts in ~/Scripts (NixOS-only scripts live in modules/nixos/scripts.nix)
  home.file."Scripts/llama-fetch" = {
    source = ../modules/scripts/llama-fetch;
    executable = true;
  };
  home.file."Scripts/llama" = {
    source = ../modules/scripts/llama;
    executable = true;
  };

  # Ensure the screenshot target dir exists (macOS silently falls back to
  # the Desktop if it's missing). Matches screencapture.location on macOS.
  home.activation = lib.mkIf pkgs.stdenv.isDarwin {
    createScreenshotsDir = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      run mkdir -p "$HOME/Pictures/screenshots"
    '';
  };

  # MangoHud config (Linux only). Writes ~/.config/MangoHud/MangoHud.conf only —
  # enableSessionWide is intentionally left off, so MANGOHUD=1 is NOT exported.
  # Activate per-game in Steam with the `mangohud %command%` launch option.
  programs.mangohud = lib.mkIf pkgs.stdenv.isLinux {
    enable = true;
    settings = {
      # FPS cap, matched to the 165Hz monitor. 0 = uncapped.
      # Toggle cycles 165 -> 60 -> uncapped.
      fps_limit = "165,60,0";
      toggle_fps_limit = "Shift_R+F1";

      cpu_stats = true;
      cpu_temp = true;
      gpu_stats = true;
      gpu_temp = true;
      ram = true;
      vram = true;
      frametime = true;
      frame_timing = true;
      fps = true;
      position = "top-left";
      font_size = 20;
      toggle_hud = "Shift_R+F12";
    };
  };

  # Enable home-manager
  programs.home-manager.enable = true;
}