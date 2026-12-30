{ lib, pkgs }:

{
  iwdEnabled,
  wiredEnabled,
  backlightEnabled,
  batteryEnabled,
  batteryDevice,
  notificationTimeoutMs,
  # Base16 palette; only the slots used by the QML are read.
  colors,
}:

let
  networkStatus = pkgs.writeShellApplication {
    name = "network-status";
    runtimeInputs = [
      pkgs.gawk
      pkgs.gnused
      pkgs.iwd
    ];
    text = builtins.readFile ./scripts/network-status.sh;
  };

  wiredStatus = pkgs.writeShellApplication {
    name = "wired-status";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.gawk
      pkgs.iproute2
    ];
    text = builtins.readFile ./scripts/wired-status.sh;
  };

  gracefulSystemAction = pkgs.writeShellApplication {
    name = "graceful-system-action";
    runtimeInputs = [ pkgs.systemd ];
    text = builtins.readFile ./scripts/graceful-system-action.sh;
  };
in
pkgs.replaceVars ./RuntimeConfig.qml {
  iwdEnabled = lib.boolToString iwdEnabled;
  wiredEnabled = lib.boolToString wiredEnabled;
  backlightEnabled = lib.boolToString backlightEnabled;
  batteryEnabled = lib.boolToString batteryEnabled;
  inherit batteryDevice;
  notificationTimeoutMs = toString notificationTimeoutMs;

  inherit (colors)
    base00
    base01
    base02
    base03
    base05
    base08
    base0A
    base0D
    ;

  awk = lib.getExe pkgs.gawk;
  brightnessctl = lib.getExe pkgs.brightnessctl;
  cal = lib.getExe' pkgs.util-linux "cal";
  cat = lib.getExe' pkgs.coreutils "cat";
  env = lib.getExe' pkgs.coreutils "env";
  free = lib.getExe' pkgs.procps "free";
  gracefulSystemAction = lib.getExe gracefulSystemAction;
  ip = lib.getExe' pkgs.iproute2 "ip";
  iwctl = lib.getExe' pkgs.iwd "iwctl";
  networkStatus = lib.getExe networkStatus;
  pavucontrol = lib.getExe pkgs.pavucontrol;
  shell = lib.getExe pkgs.bash;
  swaymsg = lib.getExe' pkgs.sway "swaymsg";
  systemdRun = lib.getExe' pkgs.systemd "systemd-run";
  udevadm = lib.getExe' pkgs.systemd "udevadm";
  wiredStatus = lib.getExe wiredStatus;
}
