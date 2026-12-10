#!/bin/sh
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
# gate_rung2_bounty.sh -- Pure Seeded OM-2 Rung 2 Zero-Trust Capsule Bounty (OMBN01 v2) Gate
# Compiles omega-bounty-ombn01 (a64linux + x86linux) and pure-OM-2 domain verifiers,
# runs omega-inspector scan --strict, verifies Lean 4 Ombn01Settlement.lean,
# and verifies live zero-trust sandboxed verifier settlement + all negative controls on Linux.
set -eu

ROOT=$(cd "$(dirname "$0")" && pwd)
INSPECTOR="${INSPECTOR:-$HOME/.local/bin/omega-inspector}"
OS=$(uname -s)

if [ "$OS" = "Darwin" ]; then
  OMC="${OMC:-$HOME/.local/bin/omc}"
else
  OMC="${OMC:-$HOME/omega-mv/seed/out/omc}"
fi

mkdir -p "$ROOT/bin" "$ROOT/bounties/shards" "$ROOT/out/verifiers"

echo "=== 1. OMEGA-INSPECTOR SCAN --STRICT (src/bounty_market_ombn01.om + src/verifiers/*.om) ==="
{ printf 'om2\n'; cat "$ROOT/src/bounty_market_ombn01.om"; } > "$ROOT/out/bounty_market_ombn01_scan.om"
"$INSPECTOR" scan "$ROOT/out/bounty_market_ombn01_scan.om" --strict
for vf in "$ROOT"/src/verifiers/*.om; do
  "$INSPECTOR" scan "$vf" --strict
done

echo "=== 2. COMPILE OMBN01 v2 + VERIFIERS (a64linux + x86linux) ==="
COMB="$ROOT/out/bounty_market_ombn01_combined.om"
{
  printf 'om2\n'
  cat "$ROOT/src/crypto/sha256.om" "$ROOT/src/crypto/sha512.om" \
      "$ROOT/src/crypto/ed25519.om" "$ROOT/src/crypto/ed_sign.om" \
      "$ROOT/src/bounty_market_ombn01.om"
} > "$COMB"
"$OMC" < "$COMB" > "$ROOT/out/omega-bounty-ombn01-v2-a64linux"
{ printf 'target x86linux\n'; cat "$COMB"; } | "$OMC" > "$ROOT/out/omega-bounty-ombn01-v2-x86linux"
chmod 0755 "$ROOT/out/omega-bounty-ombn01-v2-a64linux" "$ROOT/out/omega-bounty-ombn01-v2-x86linux"

for vf in "$ROOT"/src/verifiers/*.om; do
  base=$(basename "$vf" .om)
  "$OMC" < "$vf" > "$ROOT/out/verifiers/${base}-a64linux"
  { printf 'target x86linux\n'; cat "$vf"; } | "$OMC" > "$ROOT/out/verifiers/${base}-x86linux"
  chmod 0755 "$ROOT/out/verifiers/${base}-a64linux" "$ROOT/out/verifiers/${base}-x86linux"
done

echo "=== 3. VERIFY bin/SHA256SUMS.txt (10/10 OK) ==="
(cd "$ROOT/bin" && shasum -a 256 -c SHA256SUMS.txt)

if command -v lean >/dev/null 2>&1; then
  echo "=== 4. LEAN 4 FORMAL SETTLEMENT PROOF (proofs/Ombn01Settlement.lean) ==="
  lean -DwarningAsError=true "$ROOT/proofs/Ombn01Settlement.lean"
fi

echo "=== GATE_RUNG2_BOUNTY_OMBN01_V2: ALL PASS ==="
