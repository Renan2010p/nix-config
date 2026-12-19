{
  description = "Renan's portable Nix + Home Manager configuration for Arch Linux and other distros";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    firefox-nightly = {
      url = "github:nix-community/flake-firefox-nightly";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-flatpak = {
      url = "github:gmodena/nix-flatpak/?ref=v0.8.0";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      firefox-nightly,
      nix-flatpak,
      ...
    }:
    let
      system = "x86_64-linux";

      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
        overlays = [
          firefox-nightly.overlays.default
          (final: prev: {
            brave-origin-nightly-bin = final.callPackage ./pkgs/brave-origin-nightly.nix { };
          })
        ];
      };

      hm = home-manager.packages.${system}.home-manager;
    in
    {
      # Change "renan" here (and in home.nix) if using another user.
      homeConfigurations.renan = home-manager.lib.homeManagerConfiguration {
        inherit pkgs;
        modules = [
          nix-flatpak.homeManagerModules.nix-flatpak
          ./home.nix
        ];
      };

      apps.${system} = {
        home-manager = {
          type = "app";
          program = "${hm}/bin/home-manager";
        };
        default = self.apps.${system}.home-manager;
      };

      packages.${system} = {
        brave-origin-nightly-bin = pkgs.brave-origin-nightly-bin;
        firefox-nightly-bin = pkgs.firefox-nightly-bin;
      };

      formatter.${system} = pkgs.nixfmt;
    };
}
