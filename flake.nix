{
  description = "Valen's Compacted Flake";

  inputs = {

    nixpkgs = {
      url = "github:NixOS/nixpkgs/nixos-26.11";
      flake = true;
    };

    unixpkgs = {
      url = "github:NixOS/nixpkgs/nixos-unstable";
      flake = true;
    };

    valenpkgs = {
      url = "git+https://git.valentinus.dev/valeninki/nixpkgs";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    steam-tui = {
      url = "git+https://git.valentinus.dev/valeninki/steam-tui";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "unixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    pre-commit-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "unixpkgs";
    };

    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-hardware = {
      url = "github:NixOS/nixos-hardware";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    disko = {
      url = "github:nix-community/disko/latest";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    stylix = {
      url = "github:nix-community/stylix/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    yazi-agent = {
      url = "git+https://src.krea.to/kreato/yazi";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

  };

  outputs =
    inputs:
    inputs.flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
      ];

      imports = [
        ./hosts/flake-module.nix
        ./modules/home-manager/flake-module.nix
        inputs.pre-commit-hooks.flakeModule
      ];

      perSystem = { pkgs, ... }: {
        checks.quickshell-qml = pkgs.callPackage ./modules/home-manager/desktop/qshell/check.nix { };

        pre-commit.settings.hooks = {
          nixfmt.enable = true;
          nil.enable = true;
          deadnix.enable = true;
          statix.enable = true;
        };
      };
    };
}
