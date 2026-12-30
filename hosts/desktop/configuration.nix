# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{
  pkgs,
  ...
}:

{
  boot = {
    loader = {
      systemd-boot = {
        enable = true;
      };
      efi = {
        canTouchEfiVariables = true;
        efiSysMountPoint = "/boot";
      };
      timeout = 1;
    };
  };

  networking = {
    hostName = "desktop";
    hostId = "8460159f";
    interfaces = {
      enp34s0 = {
        wakeOnLan = {
          enable = true;
        };
      };
    };
    firewall = {
      allowedUDPPorts = [ 9 ];
      allowedUDPPortRanges = [
        {
          from = 4000;
          to = 4007;
        }
        {
          from = 8000;
          to = 8010;
        }
      ];
    };
  };

  services = {
    scx-loader.config.default_sched = "scx_bpfland";
    zfs.autoScrub.enable = true;
  };

  # greetd is Type=idle, so a pending wait-online job delays the login prompt.
  systemd.network.wait-online.enable = false;

  nix = {
    daemonCPUSchedPolicy = "idle";
    settings = {
      connect-timeout = 5;
      max-jobs = 2;
      cores = 8;
    };
    optimise.dates = [ "weekly" ];
  };

  stylix = {
    image = ../../assets/Wallpapers/1920x1080/snowed_mountain.png;
    # Skipping fixup cuts four minutes from this uncached build; the icons are
    # identical.
    icons.package =
      (pkgs.papirus-icon-theme.override {
        color = "white";
      }).overrideAttrs
        { dontFixup = true; };
    cursor = {
      package = pkgs.catppuccin-cursors.mochaLight;
      name = "catppuccin-mocha-light-cursors";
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

  profiles = {
    gaming = {
      steam = {
        enable = true;
      };
    };
  };

}
