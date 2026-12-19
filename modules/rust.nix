{ config, pkgs, lib, ... }:

let
  cfg = config.my.rust;
  rustup = pkgs.rustup;
  rustupHome = "${config.home.homeDirectory}/.rustup";
  cargoHome = "${config.home.homeDirectory}/.cargo";

  # Installs stable and nightly via rustup (idempotent) and sets stable as default.
  rustupToolchains = pkgs.writeShellScript "rustup-toolchains" ''
    set -eu
    export RUSTUP_HOME="${rustupHome}"
    export CARGO_HOME="${cargoHome}"
    if [ -e /etc/ssl/certs/ca-certificates.crt ]; then
      export SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt
    fi
    export PATH="${rustup}/bin:$PATH"

    for tc in stable nightly; do
      if ! ${rustup}/bin/rustup toolchain list 2>/dev/null | grep -q "^$tc"; then
        echo "rustup: installing toolchain $tc..."
        ${rustup}/bin/rustup toolchain install "$tc" --profile default --no-self-update || true
      fi
      ${rustup}/bin/rustup component add rust-analyzer --toolchain "$tc" >/dev/null 2>&1 || true
      ${rustup}/bin/rustup component add rustfmt clippy --toolchain "$tc" >/dev/null 2>&1 || true
    done

    if ${rustup}/bin/rustup toolchain list 2>/dev/null | grep -q '^stable'; then
      ${rustup}/bin/rustup default stable >/dev/null 2>&1 || true
    fi
  '';
in
{
  config = lib.mkIf cfg.enable {
    home.packages = [ rustup ];

    home.sessionVariables = {
      RUSTUP_HOME = rustupHome;
      CARGO_HOME = cargoHome;
    };

    # Runs on each activation; skips already-installed toolchains.
    home.activation.rustupToolchains = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      if [ -z "''${DRY_RUN:-}" ]; then
        run ${rustupToolchains} || true
      fi
    '';
  };
}
