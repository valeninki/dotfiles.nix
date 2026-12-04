{ lib, pkgs, ... }:

{
  services = {
    networkd-dispatcher = {
      enable = true;
      rules."50-tailscale" = {
        onState = [ "routable" ];
        script = ''
          if [ "$IFACE" = end0 ]; then
            ${lib.getExe pkgs.ethtool} -K "$IFACE" rx-udp-gro-forwarding on rx-gro-list off
          fi
        '';
      };
    };
  };
}
