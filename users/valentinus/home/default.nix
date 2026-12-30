{
  inputs,
  pkgs,
  unixpkgs,
  ...
}:

{
  home = {
    stateVersion = "25.11";
    username = "valentinus";
    homeDirectory = "/home/valentinus";

    packages = with pkgs; [

      ## Fonts
      nerd-fonts.fira-code
      inter

      ## Must have packages
      sops
      ssh-to-age
      xdg-user-dirs
      scrcpy
      openssl
      sl

      ## ADB
      android-tools
      heimdall

      ## Monitoring Packages
      htop
      btop
      nvtopPackages.amd
      inxi
      gping
      gdu
      dua
      iotop

      ## Editing Things
      unixpkgs.obsidian
      gimp
      inkscape
      upscayl
      obs-studio
      pulsemixer
      alsa-utils
      easyeffects
      unzip
      unixpkgs.picard
      easytag
      ffmpeg
      binutils
      handbrake
      mpv
      vlc

      ## Coding Things
      distrobox
      bun
      # Claude Code hooks start as `node …`; ADR-0004 makes Node their runtime.
      nodejs_24

      ## Network Things
      ethtool
      nmap
      whois
      traceroute
      bind
      tcpdump
      mtr
      tshark
      termshark
      geoipWithDatabase

      ## VPN
      amneziawg-tools
      #openvpn3

      ## Kubernetes Packages
      k0sctl
      k3s
      kubernetes-helm
      unixpkgs.flux9s

      ## User packages
      ungoogled-chromium
      jellyfin-tui
      unixpkgs.equibop
      unixpkgs.telegram-desktop
      unixpkgs.protonup-qt
      moonlight-qt
      gtkhash
      remmina
      amberol
      chessx
      rustdesk-flutter
      prismlauncher
      libreoffice
      darktable
      zathura
      freecad
    ];
  };

  fonts = {
    fontconfig = {
      enable = true;
    };
  };

  programs = {
    home-manager = {
      enable = true;
    };
    fastfetch.enable = true;
  };

  valentinus.apps.obsidian = {
    enable = true;
    vaults = [ "Nextcloud/Documents/Vault" ];
  };

  services = {
    polkit-gnome.enable = true;
  };

  dconf = {
    settings = {
      "org/virt-manager/virt-manager/connections" = {
        autoconnect = [ "qemu:///system" ];
        uris = [ "qemu:///system" ];
      };
    };
  };

  xdg = {
    configFile."mpv/mpv.conf".text = ''
      hwdec=auto-safe
    '';
    mimeApps = {
      enable = true;
      defaultApplications = {
        "inode/directory" = [ "pcmanfm.desktop" ];
        "x-scheme-handler/https" = [ "chromium-browser.desktop" ];
        "x-scheme-handler/discord" = [ "equibop.desktop" ];
        "x-scheme-handler/tg" = [ "org.telegram.desktop.desktop" ];
        "x-scheme-handler/tonsite" = [ "org.telegram.desktop.desktop" ];
      };
      associations = {
        added = {
          "x-scheme-handler/tg" = [ "org.telegram.desktop.desktop" ];
          "x-scheme-handler/tonsite" = [ "org.telegram.desktop.desktop" ];
        };
      };
    };
  };

  imports = [ inputs.self.homeModules.full-desktop ];

}
