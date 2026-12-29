{
  config,
  lib,
  options,
  pkgs,
  valenpkgs,
  ...
}:

{
  imports = [
    ./base.nix
    ./services/stylix.nix
    ./services/print.nix
  ];

  boot = {
    kernelPackages = lib.mkDefault pkgs.linuxPackages_6_18;
    tmp.cleanOnBoot = true;

    # Sized for the 1 GiB ESP; lanzaboote (thinkpad) inherits this limit.
    loader.systemd-boot.configurationLimit = lib.mkDefault 8;

    kernelModules = [ "v4l2loopback" ];
    extraModulePackages = [ config.boot.kernelPackages.v4l2loopback ];
    extraModprobeConfig = ''
      options v4l2loopback exclusive_caps=1 card_label="Virtual Camera"
    '';

    kernel.sysctl = {
      "vm.swappiness" = 10;
      "net.ipv4.tcp_fin_timeout" = 30;
      "net.ipv4.tcp_max_syn_backlog" = 5000;
      "net.ipv4.tcp_rmem" = "4096 131072 12582912";
      "net.ipv4.tcp_wmem" = "4096 87380 4194304";
      "net.ipv4.tcp_congestion_control" = "bbr";
      "net.core.netdev_max_backlog" = 2000;
      "net.core.default_qdisc" = "fq";
      "net.core.rmem_max" = 2097152;
      "net.core.wmem_max" = 2097152;
      "net.ipv4.tcp_syncookies" = 1;
      "net.ipv4.icmp_echo_ignore_broadcasts" = 1;
      "fs.protected_hardlinks" = 1;
      "fs.protected_symlinks" = 1;
      "fs.protected_fifos" = 2;
      "fs.protected_regular" = 2;
    };
  };

  networking = {
    networkmanager.enable = false;
    useNetworkd = true;
    useDHCP = lib.mkDefault true;

    firewall = {
      trustedInterfaces = [
        "virbr0"
        "awg0"
      ];
    };
  };

  security = {
    polkit.enable = true;
    rtkit = {
      enable = true;
    };
  };

  hardware = {
    acpilight.enable = true;
    graphics = {
      enable = true;
      enable32Bit = true;
    };
  };

  systemd = {
    services = {
      libvirtd = {
        path = [ pkgs.nftables ];
      };
    };
  };

  environment = {
    pathsToLink = [ "/share/icons" ];
    systemPackages = with pkgs; [
      git
      gparted
      e2fsprogs
      libva-utils
      lm_sensors
      nvme-cli
      pciutils
      smartmontools
      usbutils
      v4l-utils
      vulkan-tools
      wayland-utils
      pipewire.jack
      #      valenpkgs.devilutionx
      valenpkgs.topmem
      valenpkgs.netui
    ];
  };

  services = {
    scx-loader.enable = true;
    speechd.enable = false;
    gvfs.enable = true;
    udisks2.enable = true;

    greetd = {
      enable = true;
      settings.default_session = {
        # greetd's TOML parser rejects multi-line and literal strings: keep the
        # command on one line without double quotes.
        command =
          let
            c = config.lib.stylix.colors;
          in
          lib.escapeShellArgs [
            (lib.getExe pkgs.tuigreet)
            "--time"
            "--asterisks"
            "--user-menu"
            "--greeting"
            "Welcome back, Kerem"
            "--theme"
            "container=#${c.base00};text=#${c.base05};border=#${c.base02};prompt=#${c.base0E};time=#${c.base03};action=#${c.base08};button=#${c.base05};input=#${c.base05}"
            "--cmd"
            "sway"
          ];
        user = "greeter";
      };
    };

    gnome = {
      gnome-keyring = {
        enable = true;
      };
    };
    tailscale = {
      useRoutingFeatures = "client";
    };
    pipewire = {
      enable = true;
      alsa = {
        enable = true;
        support32Bit = true;
      };
      pulse = {
        enable = true;
      };
    };
    mullvad-vpn = {
      enable = true;
      gui.enable = true;
    };
  };

  programs = {
    sway = {
      enable = true;
      # Installed by Home Manager (modules/home-manager/desktop/sway.nix).
      package = null;
      # Vicinae replaces the default wmenu launcher.
      extraPackages = lib.remove pkgs.wmenu options.programs.sway.extraPackages.default;
      xwayland.enable = true;
    };
    wireshark.enable = true;
    virt-manager = {
      enable = true;
    };
  };

  virtualisation = {
    libvirtd = {
      enable = true;
      qemu.package = pkgs.qemu_kvm;
    };
    spiceUSBRedirection = {
      enable = true;
    };
  };

  xdg = {
    autostart = {
      enable = true;
    };
    portal = {
      enable = true;
    };
  };

  nix = {
    settings = {
      download-buffer-size = 134217728;
    };
  };

}
