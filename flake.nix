{
  description = "Configuração portátil do Renan: Nix + Home Manager para Arch Linux e outras distros";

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
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      firefox-nightly,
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
      # Troque "renan" aqui (e em home.nix) se for usar outro usuário.
      homeConfigurations.renan = home-manager.lib.homeManagerConfiguration {
        inherit pkgs;
        modules = [ ./home.nix ];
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
    };
}
