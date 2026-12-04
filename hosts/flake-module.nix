{
  config,
  inputs,
  ...
}:

let
  repo =
    name: arch:
    (import inputs.${name} {
      system = arch;
      config.allowUnfree = true;
    });

  mkHost =
    {
      name,
      system ? "x86_64-linux",
      modules,
      nixpkgsConfig ? { },
    }:
    inputs.nixpkgs.lib.nixosSystem {
      inherit system;
      specialArgs = {
        unixpkgs = repo "unixpkgs" system;
        inherit inputs;
      };
      modules = [
        {
          nixpkgs.pkgs = import inputs.nixpkgs {
            inherit system;
            config = {
              allowUnfree = true;
            }
            // nixpkgsConfig;
          };
        }
        ../secrets
        ./${name}
      ]
      ++ modules;
    };

  mkDesktopHost =
    {
      name,
      gaming ? false,
    }:
    mkHost {
      inherit name;
      modules = [
        ../modules/nixos/base-desktop.nix
        ../modules/nixos/valenpkgs.nix
      ]
      ++ inputs.nixpkgs.lib.optional gaming ../modules/nixos/gaming
      ++ [
        (inputs.self + "/users/valentinus")
        inputs.home-manager.nixosModules.home-manager
        inputs.disko.nixosModules.disko
      ];
    };
in
{
  flake = {
    nixosConfigurations = {
      desktop = mkDesktopHost {
        name = "desktop";
        gaming = true;
      };

      thinkpad = mkDesktopHost {
        name = "thinkpad";
      };

      pi = mkHost {
        system = "aarch64-linux";
        name = "pi";
        modules = [
          inputs.nixos-hardware.nixosModules.raspberry-pi-4
          inputs.disko.nixosModules.disko
          ../modules/nixos/base-server.nix
          ../modules/nixos/services/garage.nix
        ];
      };
    };
  };

  perSystem =
    { lib, pkgs, ... }:
    {
      # `nix flake check` does not instantiate nixosConfigurations; this forces every host's toplevel.
      checks.nixos-hosts = pkgs.writeText "nixos-hosts" (
        lib.concatLines (
          lib.mapAttrsToList (
            name: host:
            "${name} ${builtins.unsafeDiscardStringContext host.config.system.build.toplevel.drvPath}"
          ) config.flake.nixosConfigurations
        )
      );
    };
}
