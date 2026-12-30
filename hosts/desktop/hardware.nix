{
  config,
  lib,
  modulesPath,
  ...
}:

{
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
  ];

  boot = {
    zfs = {
      forceImportRoot = false;
    };
    initrd = {
      availableKernelModules = [
        "nvme"
        "xhci_pci"
        "ahci"
        "usbhid"
        "usb_storage"
        "sd_mod"
      ];
      kernelModules = [ "lz4" ];
    };

    kernelModules = [
      "kvm-amd"
    ];
    kernelParams = [
      "zswap.enabled=1"
      "zswap.compressor=lz4"
      "zswap.max_pool_percent=50"
      "zfs.zfs_arc_max=4294967296"
      "snd_hda_intel.enable=0,1"
    ];
  };

  hardware = {
    cpu = {
      amd = {
        updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
      };
    };
  };

  powerManagement = {
    cpuFreqGovernor = "performance";
  };

  nixpkgs = {
    hostPlatform = lib.mkDefault "x86_64-linux";
  };
}
