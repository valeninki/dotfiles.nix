{ inputs, ... }:

{
  imports = [
    inputs.steam-tui.homeManagerModules.default
  ];

  programs.steam-tui = {
    enable = true;
  };

  programs.cargo = {
    enable = true;
    package = null;
    settings.build.jobs = 6;
  };

  valentinus.desktop.quickshell = {
    enable = true;
    capabilities = {
      iwd.enable = false;
      backlight.enable = false;
      battery.enable = false;
    };
  };

  wayland.windowManager.sway.config.output = {
    "HDMI-A-1" = {
      mode = "1920x1080@74.97Hz";
      position = "0 0";
      scale = "1";
    };
  };

}
