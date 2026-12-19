{ lib
, stdenv
, fetchurl
, autoPatchelfHook
, makeWrapper
, pkg-config
, gmp
, mpfr
, libmpc
, zlib
}:

stdenv.mkDerivation {
  pname = "ps2dev";
  version = "2.0.0";

  src = fetchurl {
    url = "https://github.com/ps2dev/ps2dev/releases/download/v2.0.0/ps2dev-ubuntu-latest.tar.gz";
    hash = "sha256-yOXe3M9iCE1HaJTojNBFG1fx7SiOdB6zwSYwEKr/wCg=";
  };

  # The tarball extracts into ./ps2dev; keep the build root as-is.
  sourceRoot = ".";

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
  ];

  buildInputs = [
    stdenv.cc.cc.lib
    gmp
    mpfr
    libmpc
    zlib
  ];

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    mkdir -p "$out"
    cp -a ps2dev "$out/ps2dev"
    chmod -R u+w "$out/ps2dev"
    rm -f "$out/ps2dev/test.tmp" "$out/ps2dev/ps2sdk/test.tmp"

    # Patch build-machine paths in text files (.pc, .cmake, libtool .la, ldscripts, *-config).
    grep -rIl '/__w/ps2dev/ps2dev/ps2dev' "$out/ps2dev" | while IFS= read -r f; do
      sed -i "s|/__w/ps2dev/ps2dev/ps2dev|$out/ps2dev|g" "$f"
    done

    export PS2DEV="$out/ps2dev"
    export PS2SDK="$out/ps2dev/ps2sdk"
    export GSKIT="$out/ps2dev/gsKit"

    mkdir -p "$out/bin"

    wrap_ps2_tool() {
      local tool="$1" name="$2"
      makeWrapper "$tool" "$out/bin/$name" \
        --set PS2DEV "$PS2DEV" \
        --set PS2SDK "$PS2SDK" \
        --set GSKIT "$GSKIT" \
        --prefix PATH : "$PS2DEV/bin:$PS2DEV/ee/bin:$PS2DEV/iop/bin:$PS2DEV/dvp/bin:$PS2SDK/bin:${lib.makeBinPath [ pkg-config ]}"
    }

    # Expose every tool in $out/bin with PS2DEV/PS2SDK/GSKIT preconfigured.
    for dir in "$PS2DEV/bin" "$PS2SDK/bin" "$PS2DEV/dvp/bin" "$PS2DEV/iop/bin" "$PS2DEV/ee/bin"; do
      [ -d "$dir" ] || continue
      for f in "$dir"/*; do
        [ -f "$f" ] && [ -x "$f" ] || continue
        wrap_ps2_tool "$f" "$(basename "$f")"
      done
    done

    # Short aliases: ee-* for the R5900 (Emotion Engine) toolchain,
    # iop-* for the R3000 (IOP) toolchain.
    for f in "$PS2DEV"/ee/bin/mips64r5900el-ps2-elf-*; do
      [ -f "$f" ] || continue
      n="$(basename "$f")"
      ln -sf "$n" "$out/bin/ee-''${n#mips64r5900el-ps2-elf-}"
    done

    for f in "$PS2DEV"/iop/bin/mipsel-none-elf-*; do
      [ -f "$f" ] || continue
      n="$(basename "$f")"
      ln -sf "$n" "$out/bin/iop-''${n#mipsel-none-elf-}"
    done

    # Setup hook for Nix dev shells (nix develop).
    mkdir -p "$out/nix-support"
    cat > "$out/nix-support/setup-hook" <<EOF
    export PS2DEV="$out/ps2dev"
    export PS2SDK="$PS2DEV/ps2sdk"
    export GSKIT="$PS2DEV/gsKit"
    export PATH="$out/bin:\$PATH"
    EOF

    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preCheck

    "$out/bin/ee-gcc" --version | grep -q 'mips64r5900el-ps2-elf'
    "$out/bin/ee-g++" --version | grep -q 'mips64r5900el-ps2-elf'
    "$out/bin/mips64r5900el-ps2-elf-gcc" --version | grep -q '15\.2\.0'
    "$out/bin/mips64r5900el-ps2-elf-pkg-config" --version >/dev/null

    tmp="$(mktemp -d)"
    cat > "$tmp/hello.c" <<'EOF'
    int main(void) { return 0; }
    EOF
    "$out/bin/ee-gcc" -c "$tmp/hello.c" -o "$tmp/hello.o"
    "$out/bin/ee-gcc" -T"$PS2SDK/ee/startup/linkfile" -o "$tmp/hello.elf" "$tmp/hello.o" -lc
    rm -rf "$tmp"

    runHook postCheck
  '';

  meta = {
    description = "PlayStation 2 development environment: R5900 EE GCC, IOP toolchain, DVP assembler, PS2SDK, gsKit, ps2client and ps2-packer";
    homepage = "https://github.com/ps2dev/ps2dev";
    license = with lib.licenses; [ gpl3Plus lgpl3Plus mit ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "ee-gcc";
  };
}
