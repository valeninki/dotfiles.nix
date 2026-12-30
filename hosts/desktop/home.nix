{ inputs, pkgs, ... }:

{
  imports = [
    inputs.steam-tui.homeManagerModules.default
  ];

  programs = {
    steam-tui = {
      enable = true;
    };

    cargo = {
      enable = true;
      package = null;
      settings = {
        build.jobs = 6;
        profile.dev.debug = "line-tables-only";
      };
    };

    # Every ZFS dataset counts as its own disk, so the default disk module hides
    # the real usage; show the pools instead.
    fastfetch = {
      package = pkgs.fastfetch.override { zfsSupport = true; };
      settings.modules = [
        "title"
        "separator"
        "os"
        "host"
        "kernel"
        "uptime"
        "packages"
        "shell"
        "display"
        "de"
        "wm"
        "wmtheme"
        "theme"
        "icons"
        "font"
        "cursor"
        "terminal"
        "terminalfont"
        "cpu"
        "gpu"
        "memory"
        "swap"
        {
          type = "zpool";
          key = "Pool ({name})";
          format = "{size-used} / {size-total} ({used-percentage})";
        }
        "localip"
        "locale"
        "break"
        "colors"
      ];
    };
  };

  valentinus.desktop.quickshell = {
    enable = true;
    capabilities = {
      iwd.enable = false;
      wired.enable = true;
      backlight.enable = false;
      battery.enable = false;
    };
  };

  wayland.windowManager.sway.config.output = {
    "DP-1" = {
      mode = "2560x1440@144Hz";
      position = "0 0";
      scale = "1";
      adaptive_sync = "on";
    };
    "DP-2" = {
      mode = "1920x1080@74.97Hz";
      position = "2560 0";
      scale = "1";
    };
  };

}
