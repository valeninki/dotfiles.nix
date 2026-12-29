{
  inputs,
  pkgs,
  unixpkgs,
  ...
}:

{
  users = {
    mutableUsers = true;
    users.valentinus = {
      isNormalUser = true;
      extraGroups = [
        "wheel"
        "video"
        "libvirtd"
        "kvm"
        "wireshark"
      ];
      shell = pkgs.fish;
      openssh.authorizedKeys.keys = [
        # desktop
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJsL3xFphZkGTsY/P+ZgT43avFhR1ZamFLRJptgGe7ZR valentinus@nixos"
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGJKD4C1Wkdb5T4Q3USTohWdywj8mKGiWy+HOg/934ip valentinus@thinkpad"
      ];
    };
  };

  # dconf activation runs outside the user session; GVfs crashes there and
  # leaves a dead FUSE mount on ~/.gvfs.
  systemd.services.home-manager-valentinus.environment.GIO_USE_VFS = "local";

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "backup";
    extraSpecialArgs = {
      inherit inputs unixpkgs;
    };
    sharedModules = [
      inputs.yazi-agent.homeManagerModules.yazi-agent
    ];
    users.valentinus = import ./home;
  };
}
