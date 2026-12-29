{
  pkgs,
  unixpkgs,
  ...
}:

{
  time.timeZone = "Europe/Istanbul";

  i18n.defaultLocale = "en_US.UTF-8";

  console = {
    packages = [ pkgs.terminus_font ];
    font = "ter-v16b";
    keyMap = "trq";
    earlySetup = true;
  };

  networking = {
    nftables = {
      enable = true;
    };
    nameservers = [
      "9.9.9.9#dns.quad9.net"
      "149.112.112.112#dns.quad9.net"
    ];
    firewall = {
      enable = true;
      trustedInterfaces = [
        "tailscale0"
      ];
    };
  };

  security = {
    sudo = {
      enable = false;
    };
    doas = {
      enable = true;
    };
  };

  environment = {
    systemPackages = with pkgs; [
      wget
      dmidecode
      curl
      jq
      lsof
      rsync
    ];
  };

  documentation = {
    doc.enable = false;
    nixos.enable = false;
  };

  programs = {
    fish.enable = true;
    nix-ld.enable = true;
  };

  services = {
    openssh = {
      enable = true;
      settings = {
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
        PermitRootLogin = "no";
      };
    };

    # Opportunistic DoT falls back to plain DNS and does not resist an active
    # downgrade.
    resolved = {
      enable = true;
      settings = {
        Resolve = {
          DNSOverTLS = "opportunistic";
          DNSSEC = "allow-downgrade";
          Domains = [ "~." ];
        };
      };
    };
    tailscale = {
      enable = true;
      package = unixpkgs.tailscale;
      # extraUpFlags only apply together with authKeyFile.
      extraSetFlags = [
        "--accept-dns"
        "--ssh"
      ];
    };
  };

  nix = {
    settings.experimental-features = [
      "nix-command"
      "flakes"
    ];
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 30d";
      persistent = true;
    };
    optimise.automatic = true;
  };
}
