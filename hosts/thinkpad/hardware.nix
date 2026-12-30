{
  config,
  lib,
  modulesPath,
  pkgs,
  ...
}:

{
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
  ];

  boot = {
    initrd = {
      availableKernelModules = [
        "nvme"
        "xhci_pci"
        "usbhid"
        "usb_storage"
        "sd_mod"
      ];
      kernelModules = [
        "lz4"
        "amdgpu"
        "dm_crypt"
        "cryptd"
        "aesni_intel"
      ];
    };

    kernelModules = [
      "kvm-amd"
    ];
    kernelParams = [
      "zswap.enabled=1"
      "zswap.compressor=lz4"
      "zswap.max_pool_percent=20"
      "zswap.shrinker_enabled=1"
      # Keep the host memory buffer off: the corrupt files found by scrub were
      # written before it was disabled (cause unproven).
      "nvme.max_host_mem_size_mb=0"
      "nvme_core.default_ps_max_latency_us=5500"
      "amdgpu.abmlevel=0"
    ];
    kernel.sysctl."vm.swappiness" = lib.mkForce 100;
  };

  hardware = {
    cpu = {
      amd = {
        updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
      };
    };
  };

  services = {
    fprintd = {
      enable = true;
      tod = {
        enable = true;
        driver = pkgs.libfprint-2-tod1-goodix-550a;
      };
    };
    fwupd = {
      enable = true;
    };
    udev = {
      # Set uaccess before systemd's 71-seat/73-seat-late rules assign USB ACLs.
      packages = [
        (pkgs.writeTextDir "lib/udev/rules.d/70-samloader.rules" ''
          SUBSYSTEM=="usb", ATTR{idVendor}=="04e8", TAG+="uaccess", ENV{ID_MM_DEVICE_IGNORE}="1"
        '')
      ];
      extraRules = ''
        # ALSA's capture switch does not match the default PipeWire digital mic.
        ACTION=="add", SUBSYSTEM=="leds", KERNEL=="platform::micmute", RUN+="${pkgs.coreutils}/bin/chgrp video /sys/class/leds/platform::micmute/brightness", RUN+="${pkgs.coreutils}/bin/chmod g+w /sys/class/leds/platform::micmute/brightness"
      '';
    };
  };

  nixpkgs = {
    hostPlatform = lib.mkDefault "x86_64-linux";
  };

}
