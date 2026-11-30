#!/usr/bin/env bash
# Build all Pure Seeded OM-2 static ELF binaries for x86_64 Linux & AArch64 Linux (Pi 5 / ARM64)
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OMC="${OMC:-$HOME/.local/bin/omc}"
mkdir -p "$ROOT/bin"

CRYPTO="
$ROOT/src/crypto/sha256.om
$ROOT/src/crypto/sha512.om
$ROOT/src/crypto/ed25519.om
$ROOT/src/crypto/ed_sign.om
$ROOT/src/crypto/chacha.om
$ROOT/src/crypto/x25519.om
"

build_pair() {
  local NAME="$1"
  shift
  for ARCH in x86linux a64linux; do
    local HDR="om2"
    if [ "$ARCH" = "x86linux" ]; then
      HDR="target x86linux\nom2"
    fi
    {
      printf "${HDR}\n"
      cat "$@"
    } | "$OMC" > "$ROOT/bin/${NAME}-${ARCH}.tmp"
    chmod 0755 "$ROOT/bin/${NAME}-${ARCH}.tmp"
    mv -f "$ROOT/bin/${NAME}-${ARCH}.tmp" "$ROOT/bin/${NAME}-${ARCH}"
  done
}

echo "Building omega-droid-node (x86linux + a64linux)..."
build_pair omega-droid-node $CRYPTO \
  "$ROOT/src/plat_linux.om" "$ROOT/src/util.om" "$ROOT/src/proto.om" \
  "$ROOT/src/dns_linux.om" "$ROOT/src/droid_node.om"

echo "Building omega-forge-mirror (x86linux + a64linux)..."
build_pair omega-forge-mirror \
  "$ROOT/src/plat_linux.om" "$ROOT/src/util.om" "$ROOT/src/forge_mirror.om"

echo "Building omega-credit-ledger (x86linux + a64linux)..."
build_pair omega-credit-ledger \
  "$ROOT/src/crypto/sha512.om" "$ROOT/src/crypto/ed25519.om" \
  "$ROOT/src/plat_linux.om" "$ROOT/src/util.om" "$ROOT/src/credit_ledger.om"

(
  cd "$ROOT/bin"
  shasum -a 256 omega-droid-node-* omega-forge-mirror-* omega-credit-ledger-* > SHA256SUMS.txt
)
ls -lh "$ROOT/bin/"
cat "$ROOT/bin/SHA256SUMS.txt"
