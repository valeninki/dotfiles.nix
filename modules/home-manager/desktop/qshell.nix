{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.valentinus.desktop.quickshell;

  iconDataDirs = lib.concatStringsSep ":" [
    "${config.gtk.iconTheme.package}/share"
    "${pkgs.hicolor-icon-theme}/share"
    "${pkgs.kdePackages.breeze-icons}/share"
  ];

  quickshellForSway = pkgs.writeShellApplication {
    name = "quickshell-for-sway";
    text = ''
      if [[ -z "''${SWAYSOCK:-}" ]]; then
        echo "quickshell-for-sway: SWAYSOCK is not set" >&2
        exit 1
      fi

      export I3SOCK="$SWAYSOCK"
      export XDG_DATA_DIRS="${iconDataDirs}:''${XDG_DATA_DIRS:-/run/current-system/sw/share:${config.home.profileDirectory}/share}"
      exec ${lib.getExe config.programs.quickshell.package} "$@"
    '';
  };

  runtimeConfig = import ./qshell/runtime-config.nix { inherit lib pkgs; } {
    iwdEnabled = cfg.capabilities.iwd.enable;
    wiredEnabled = cfg.capabilities.wired.enable;
    backlightEnabled = cfg.capabilities.backlight.enable;
    batteryEnabled = cfg.capabilities.battery.enable;
    batteryDevice = cfg.capabilities.battery.device;
    inherit (cfg) notificationTimeoutMs;
    colors = config.lib.stylix.colors;
  };

  qmlFiles = [
    "Bar.qml"
    "Notifications.qml"
    "NotificationCenter.qml"
    "Osd.qml"
    "PopupCoordinator.qml"
    "ShellBackend.qml"
    "Tray.qml"
    "TrayMenuPopup.qml"
    "shell.qml"
  ];

  qmlConfigFiles = lib.listToAttrs (
    map (name: {
      name = "quickshell/${name}";
      value.source = ./qshell/${name};
    }) qmlFiles
  );

in
{
  options.valentinus.desktop.quickshell = {
    enable = lib.mkEnableOption "the Quickshell desktop shell";

    capabilities = {
      iwd.enable = lib.mkEnableOption "iwd-backed Wi-Fi controls";
      wired.enable = lib.mkEnableOption "wired network status";
      backlight.enable = lib.mkEnableOption "backlight controls";
      battery = {
        enable = lib.mkEnableOption "battery status";
        device = lib.mkOption {
          type = lib.types.strMatching "[A-Za-z0-9._-]+";
          default = "BAT0";
          description = "Power-supply device whose capacity is shown in the bar.";
        };
      };
    };

    notificationTimeoutMs = lib.mkOption {
      type = lib.types.ints.positive;
      default = 5000;
      description = "Time before the current notification expires, in milliseconds.";
    };
  };

  config = lib.mkIf cfg.enable {
    # The Papirus theme itself comes from stylix.icons.package (the host's
    # coloured build) through config.gtk.iconTheme.package, which is used for
    # XDG_DATA_DIRS above; only its inherited themes are listed here.
    home.packages = [
      pkgs.hicolor-icon-theme
      pkgs.kdePackages.breeze-icons
    ];

    programs.quickshell = {
      enable = true;
      systemd = {
        enable = true;
        target = "sway-session.target";
      };
    };

    systemd.user.services.quickshell = {
      Unit = {
        PartOf = [ "sway-session.target" ];
        # Home Manager restarts a service only when its unit file changes, and
        # a running shell does not pick up new QML.
        X-Restart-Triggers = map (file: "${file.source}") (lib.attrValues qmlConfigFiles) ++ [
          "${runtimeConfig}"
        ];
      };
      Service = {
        ExecStart = lib.mkForce (lib.getExe quickshellForSway);
        RestartSec = 2;
      };
    };

    xdg.configFile = qmlConfigFiles // {
      "quickshell/RuntimeConfig.qml".source = runtimeConfig;
    };
  };
}
