{ pkgs, lib, ... }:

# Brave Origin Nightly empacotado a partir do .deb oficial (mesmo artefato do AUR
# brave-origin-nightly-bin). Reaproveita o make-brave.nix do nixpkgs, ajustando
# os nomes específicos da variante nightly (paths/ícone/desktop).
let
  base = pkgs.callPackage (
    import "${pkgs.path}/pkgs/applications/networking/browsers/brave/make-brave.nix" {
      pname = "brave-origin-nightly";
      version = "1.103.31";
      flavor = "origin";

      archives = {
        x86_64-linux = {
          url = "https://github.com/brave/brave-browser/releases/download/v1.103.31/brave-origin-nightly_1.103.31_amd64.deb";
          hash = "sha256-R2ZoNMV1kNWUlkB9ANRTkWkh5+KOZqR39NY4ePZcMxM=";
        };
      };

      optStem = "brave-origin-nightly";
      fileStem = "brave-origin-nightly";
      appIdStem = "com.brave.Origin.nightly";
      darwinStem = "Brave Origin";
      changelogFile = "CHANGELOG_DESKTOP_ORIGIN.md";
      homepage = "https://brave.com/origin/download-nightly";
      innerBinary = "brave";
    }
  ) { };
in
base.overrideAttrs (old: {
  installPhase = lib.replaceStrings
    [
      "/usr/bin/brave-origin-stable"
      "product_logo_\${icon}.png"
    ]
    [
      "/usr/bin/brave-origin-nightly"
      "product_logo_\${icon}_nightly.png"
    ]
    old.installPhase;
})
