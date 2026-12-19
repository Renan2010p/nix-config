{
  description = "Renan's portable Nix + Home Manager configuration for NixOS, Arch Linux and other distros";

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

    # Xlibre packages + overlay replacing xorg-server/xf86-* attributes.
    xlibre-nixos = {
      url = "github:r1w1s1/xlibre-nixos";
      flake = false;
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      firefox-nightly,
      nix-flatpak,
      xlibre-nixos,
      ...
    }@inputs:
    let
      system = "x86_64-linux";

      pkgs = import nixpkgs {
        inherit system;
        config = {
          allowUnfree = true;
          nvidia.acceptLicense = true;
          problems.handlers."gtk+".broken = "warn";
        };
        overlays = [
          firefox-nightly.overlays.default
          self.overlays.default
        ];
      };

      hm = home-manager.packages.${system}.home-manager;

      nixosIso = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = {
          inherit inputs self;
        };
        modules = [
          home-manager.nixosModules.home-manager
          ./nixos/iso.nix
        ];
      };
    in
    {
      overlays.default = final: prev: {
        brave-origin-nightly-bin = final.callPackage ./pkgs/brave-origin-nightly.nix { };
        ps2dev = final.callPackage ./pkgs/ps2dev.nix { };

        # Clang wrapper without the `cc`/`c++` symlinks, so it can coexist
        # with the gcc wrapper in the same profile (gcc owns cc/c++/cpp).
        clang-only = final.runCommand "clang-only-${final.clang.version}" { } ''
          mkdir -p "$out/bin"
          for name in clang clang++ clang-cpp; do
            if [ -e "${final.clang}/bin/$name" ]; then
              ln -s "${final.clang}/bin/$name" "$out/bin/$name"
            fi
          done
        '';

        vscode-extensions = prev.vscode-extensions // {
          jeff-hykin = (prev.vscode-extensions.jeff-hykin or { }) // {
            better-cpp-syntax = final.callPackage ./pkgs/better-cpp-syntax.nix { };
          };
        };
      };

      # Full system (NixOS): pure Nix for OS + user environment.
      nixosConfigurations.renan = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = {
          inherit inputs self;
        };
        modules = [
          home-manager.nixosModules.home-manager
          ./nixos/configuration.nix
          ./nixos/hardware-configuration.nix
        ];
      };

      # Bootable live/installer ISO (Cinnamon + Xlibre + apps + PS2DEV).
      nixosConfigurations.iso = nixosIso;

      # Home Manager standalone (Arch Linux / other distros with Nix installed).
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
        ps2dev = pkgs.ps2dev;
        iso = nixosIso.config.system.build.isoImage;
      };

      formatter.${system} = pkgs.nixfmt;
    };
}
