{
  lib,
  pkgs,
  ...
}:

let
  printServer = "10.10.20.30";
in
{
  services.printing.enable = true;

  hardware.printers = {
    ensurePrinters = [
      {
        name = "Pantum_P2500W";
        deviceUri = "ipp://${printServer}:631/printers/Pantum_P2500W";
        model = "everywhere";
        description = "Pantum P2500W Laser Printer";
        ppdOptions = {
          PageSize = "A4";
        };
      }
    ];
    ensureDefaultPrinter = "Pantum_P2500W";
  };

  # Since NixOS 26.11, cups.service's ExecStartPost provisions the queue by
  # querying the printer; away from home that fails cups.service.
  systemd.services.cups.postStart = lib.mkBefore ''
    if ! ${lib.getExe' pkgs.coreutils "timeout"} 3 ${lib.getExe pkgs.bash} -c 'exec 3<>/dev/tcp/${printServer}/631' 2>/dev/null; then
      echo "Print server ${printServer} is unreachable; keeping the existing printer queues." >&2
      exit 0
    fi
  '';
}
