# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ pkgs, ... }:

{
  boot = {
    loader = {
      efi = {
        canTouchEfiVariables = true;
        efiSysMountPoint = "/boot";
      };
      timeout = 1;
    };
    binfmt = {
      emulatedSystems = [ "aarch64-linux" ];
    };
  };

  networking = {
    hostName = "thinkpad";
    wireless = {
      iwd = {
        enable = true;
        settings = {
          General = {
            EnableNetworkConfiguration = false;
          };
        };
      };
    };
  };

  services = {
    scx-loader.config.default_sched = "scx_lavd";
    btrfs.autoScrub = {
      enable = true;
      fileSystems = [ "/" ];
    };
  };

  # greetd is Type=idle, so a pending wait-online job delays the login prompt.
  systemd.network.wait-online.enable = false;

  nix.optimise.dates = [ "weekly" ];

  # Folder colour of the Papirus icon theme, chosen for this host. Stylix
  # installs the resulting package (stylix.icons.package).
  stylix = {
    # Skipping fixup cuts four minutes from this uncached build; the icons are
    # identical.
    icons.package =
      (pkgs.papirus-icon-theme.override {
        color = "carmine";
      }).overrideAttrs
        { dontFixup = true; };
  };

  security = {
    pam = {
      services = {
        "login".fprintAuth = false;
        "swaylock".enable = true;
      };
    };
  };

  home-manager = {
    users = {
      valentinus = {
        imports = [
          ./home.nix
        ];
      };
    };
  };

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;

}
