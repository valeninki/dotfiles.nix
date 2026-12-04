_:

{

  imports = [
    ./configuration.nix
    ./hardware.nix
    ./awg.nix
    ./nix-cache.nix
    ../../modules/nixos/disko/zfs.nix
    ../../modules/nixos/services/awg-client.nix
  ];

  system.stateVersion = "25.11";

}
