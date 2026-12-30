{
  config,
  lib,
  pkgs,
  ...
}:

{
  services.udev.extraRules = ''
    SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTRS{idVendor}=="232b", ATTRS{idProduct}=="a43c", ACTION=="add", MODE="0660", GROUP="lp", SYMLINK+="pantum-printer", TAG+="systemd", ENV{SYSTEMD_WANTS}="pantum-hotplug.service"
  '';

  systemd.services."container@pantum-cups".serviceConfig = {
    DevicePolicy = lib.mkForce "closed";
    DeviceAllow = [ "char-usb_device rw" ];
  };

  systemd.services.pantum-hotplug = {
    serviceConfig.Type = "oneshot";
    script = ''
      ${pkgs.nixos-container}/bin/nixos-container run pantum-cups -- systemctl restart ipp-usb.service pantum-queue.service
    '';
  };

  containers.pantum-cups = {
    autoStart = true;
    privateNetwork = true;
    macvlans = [ "end0" ];

    bindMounts = {
      "/dev/bus/usb" = {
        hostPath = "/dev/bus/usb";
        isReadOnly = false;
      };
      "/run/secrets/cupsadmin-password" = {
        hostPath = config.sops.secrets."pi/berry_password".path;
        isReadOnly = true;
      };
    };

    config = { pkgs, ... }: {
      nixpkgs.config.allowUnfree = true;

      # The container's state was created on 26.05 without an explicit value.
      system.stateVersion = "26.05";

      # With mutable users, cupsadmin would keep its old password.
      users.mutableUsers = false;

      networking = {
        enableIPv6 = false;
        interfaces."mv-end0".ipv4.addresses = [
          {
            address = "10.10.20.30";
            prefixLength = 24;
          }
        ];
        defaultGateway = "10.10.20.1";
        nameservers = [ "10.10.20.1" ];

        firewall.enable = false;

        nftables = {
          enable = true;
          ruleset = ''
            table inet filter {
              chain input {
                type filter hook input priority filter; policy drop;

                iif "lo" accept
                ct state established,related accept

                ip protocol icmp accept

                ip saddr { 10.10.0.0/16, 100.64.0.0/10 } tcp dport 631 accept
                ip saddr { 10.10.0.0/16, 100.64.0.0/10 } udp dport 631 accept

                ip daddr 224.0.0.251 udp dport 5353 accept
              }

              chain output {
                type filter hook output priority filter; policy drop;

                oif "lo" accept
                ct state established,related accept

                ip protocol icmp accept

                ip daddr 224.0.0.251 udp dport 5353 accept
                ip daddr 10.10.20.1 tcp dport 53 accept
                ip daddr 10.10.20.1 udp dport { 53, 123 } accept
              }
            }
          '';
        };
      };

      users.users.cupsadmin = {
        isNormalUser = true;
        createHome = false;
        group = "lp";
        extraGroups = [ "wheel" ];
        hashedPasswordFile = "/run/secrets/cupsadmin-password";
      };

      environment.systemPackages = [
        pkgs.cups-filters
        pkgs.kitty.terminfo
      ];

      services = {
        ipp-usb.enable = true;

        avahi = {
          enable = true;
          nssmdns4 = true;
          settings.publish = {
            disable-publishing = false;
            disable-user-service-publishing = false;
            publish-addresses = true;
          };
        };

        printing = {
          enable = true;
          drivers = [ ];
          listenAddresses = [ "*:631" ];
          defaultShared = true;
          extraConf = ''
            ServerAlias pantum-cups pantum-cups.local 10.10.20.30 localhost 127.0.0.1
            Browsing On
            PreserveJobFiles No
            MaxJobs 100
            MaxJobsPerUser 20
            LimitRequestBody 104857600

            <Location />
              Order allow,deny
              Allow all
            </Location>

            # pantum-queue.service provisions the queue as root over the local
            # socket; root has no password here, so it cannot log in remotely.
            <Location /admin>
              Encryption Required
              AuthType Default
              Require user cupsadmin root
              Order deny,allow
              Deny from all
              Allow from 127.0.0.1
              Allow from 10.10.0.0/16
              Allow from 100.64.0.0/10
              Satisfy all
            </Location>

            <Location /admin/conf>
              Encryption Required
              AuthType Default
              Require user cupsadmin root
              Order deny,allow
              Deny from all
              Allow from 127.0.0.1
              Allow from 10.10.0.0/16
              Allow from 100.64.0.0/10
              Satisfy all
            </Location>
          '';
        };
      };

      # Not hardware.printers: since NixOS 26.11 it provisions queues in
      # cups.service's ExecStartPost, before ipp-usb (ordered after cups.service)
      # serves the printer, which fails cups.service.
      systemd.services.pantum-queue = {
        description = "Create the CUPS queue for the Pantum P2500W";
        wantedBy = [ "multi-user.target" ];
        wants = [ "ipp-usb.service" ];
        after = [
          "cups.service"
          "ipp-usb.service"
        ];
        path = [
          pkgs.cups
          pkgs.curl
        ];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
        };
        # ipp-usb answers 503 until the printer is ready; running lpadmin before
        # that fails and makes CUPS delete the existing queue.
        script = ''
          for _ in $(seq 30); do
            status=$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 http://localhost:60000/ || true)
            if [ "$status" != 000 ] && [ "$status" != 503 ]; then
              lpadmin -p Pantum_P2500W -v ipp://localhost:60000/ipp/print -m everywhere \
                -D 'Pantum P2500W Laser Printer' -o PageSize=A4 -o media=A4 -E
              lpadmin -d Pantum_P2500W
              exit 0
            fi
            sleep 1
          done
          echo "ipp-usb is not serving the printer on port 60000; queue not created" >&2
          exit 1
        '';
      };

      systemd.sockets.cups.socketConfig.FreeBind = true;
    };
  };
}
