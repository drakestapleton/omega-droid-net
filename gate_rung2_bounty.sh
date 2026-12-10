#!/bin/sh
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
# gate_rung2_bounty.sh -- Pure Seeded OM-2 Zero-Trust Capsule Bounty (OMBN01 v3 + OMER01 + OMFN03) Gate
# Compiles omega-bounty-ombn01 (a64linux + x86linux), omega-droid-funnel (a64linux + x86linux),
# and pure-OM-2 domain verifiers; runs omega-inspector scan --strict; verifies Lean 4
# Ombn01Settlement.lean; and verifies live zero-trust sandboxed verifier settlement, OMER01
# epoch rollover + cross-epoch replay refusal, OMER01 tamper detection, and OMFN03 3-stage funnel.
set -eu

ROOT=$(cd "$(dirname "$0")" && pwd)
INSPECTOR="${INSPECTOR:-$HOME/.local/bin/omega-inspector}"
OS=$(uname -s)
ARCH=$(uname -m)
PATH="$HOME/.elan/bin:$HOME/.local/bin:$PATH"
export PATH

if [ "$OS" = "Darwin" ]; then
  OMC="${OMC:-$HOME/.local/bin/omc}"
else
  OMC="${OMC:-$HOME/omega-mv/seed/out/omc}"
fi

mkdir -p "$ROOT/bin" "$ROOT/bounties/shards" "$ROOT/out/verifiers"

echo "=== 1. OMEGA-INSPECTOR SCAN --STRICT (bounty_market_ombn01 + droid_funnel_v3 + verifiers) ==="
{ printf 'om2\n'; cat "$ROOT/src/bounty_market_ombn01.om"; } > "$ROOT/out/bounty_market_ombn01_scan.om"
"$INSPECTOR" scan "$ROOT/out/bounty_market_ombn01_scan.om" --strict
{ printf 'om2\n'; cat "$ROOT/src/droid_funnel_v3.om"; } > "$ROOT/out/droid_funnel_v3_scan.om"
"$INSPECTOR" scan "$ROOT/out/droid_funnel_v3_scan.om" --strict
for vf in "$ROOT"/src/verifiers/*.om; do
  "$INSPECTOR" scan "$vf" --strict
done

echo "=== 2. COMPILE OMBN01 v3 + OMFN03 FUNNEL + VERIFIERS (a64linux + x86linux) ==="
COMB="$ROOT/out/bounty_market_ombn01_combined.om"
{
  printf 'om2\n'
  cat "$ROOT/src/crypto/sha256.om" "$ROOT/src/crypto/sha512.om" \
      "$ROOT/src/crypto/ed25519.om" "$ROOT/src/crypto/ed_sign.om" \
      "$ROOT/src/bounty_market_ombn01.om"
} > "$COMB"
"$OMC" < "$COMB" > "$ROOT/out/omega-bounty-ombn01-v3-a64linux"
{ printf 'target x86linux\n'; cat "$COMB"; } | "$OMC" > "$ROOT/out/omega-bounty-ombn01-v3-x86linux"
chmod 0755 "$ROOT/out/omega-bounty-ombn01-v3-a64linux" "$ROOT/out/omega-bounty-ombn01-v3-x86linux"

FCOMB="$ROOT/out/droid_funnel_v3_combined.om"
{
  printf 'om2\n'
  cat "$ROOT/src/crypto/sha256.om" "$ROOT/src/crypto/sha512.om" \
      "$ROOT/src/crypto/ed25519.om" "$ROOT/src/crypto/ed_sign.om" \
      "$ROOT/src/droid_funnel_v3.om"
} > "$FCOMB"
"$OMC" < "$FCOMB" > "$ROOT/out/omega-droid-funnel-a64linux"
{ printf 'target x86linux\n'; cat "$FCOMB"; } | "$OMC" > "$ROOT/out/omega-droid-funnel-x86linux"
chmod 0755 "$ROOT/out/omega-droid-funnel-a64linux" "$ROOT/out/omega-droid-funnel-x86linux"

for vf in "$ROOT"/src/verifiers/*.om; do
  base=$(basename "$vf" .om)
  if "$OMC" < "$vf" > "$ROOT/out/verifiers/${base}-a64linux.tmp" 2>/dev/null; then
    mv -f "$ROOT/out/verifiers/${base}-a64linux.tmp" "$ROOT/out/verifiers/${base}-a64linux"
    { printf 'target x86linux\n'; cat "$vf"; } | "$OMC" > "$ROOT/out/verifiers/${base}-x86linux.tmp"
    mv -f "$ROOT/out/verifiers/${base}-x86linux.tmp" "$ROOT/out/verifiers/${base}-x86linux"
    chmod 0755 "$ROOT/out/verifiers/${base}-a64linux" "$ROOT/out/verifiers/${base}-x86linux"
  else
    rm -f "$ROOT/out/verifiers/${base}-a64linux.tmp"
    test -x "$ROOT/out/verifiers/${base}-a64linux" && test -x "$ROOT/out/verifiers/${base}-x86linux"
    echo "NOTE: kept prebuilt spill-slot verifier $base (requires >= Dec 5 omc)"
  fi
done

echo "=== 3. VERIFY bin/SHA256SUMS.txt ==="
(cd "$ROOT/bin" && shasum -a 256 -c SHA256SUMS.txt)

if command -v lean >/dev/null 2>&1; then
  echo "=== 4. LEAN 4 FORMAL SETTLEMENT PROOF (proofs/Ombn01Settlement.lean) ==="
  lean -DwarningAsError=true "$ROOT/proofs/Ombn01Settlement.lean"
fi

if [ "$OS" = "Linux" ]; then
  echo "=== 5. LIVE LINUX ZERO-TRUST OMBN01 v3 (OMER01) + OMFN03 NEGATIVE CONTROLS ==="
  if [ "$ARCH" = "aarch64" ]; then
    SFX="a64linux"
  else
    SFX="x86linux"
  fi
  BM="$ROOT/bin/omega-bounty-ombn01-$SFX"
  FN="$ROOT/bin/omega-droid-funnel-$SFX"
  VER="$ROOT/out/verifiers/ver_2001_labs-$SFX"
  VER_OTHER="$ROOT/out/verifiers/ver_2002_ca-$SFX"
  SHARD="$ROOT/bounties/shards/shard_2001_labs.txt"
  TMP=$(mktemp -d /tmp/ombn_v3_gate.XXXXXX)
  trap 'rm -rf "$TMP"' EXIT

  SEED="a1000000000000000000000000000000000000000000000000000000000000a1"
  # Synthetic valid 672-byte dual-magic OMSC01 capsule header
  dd if=/dev/zero of="$TMP/test.omp" bs=1 count=672 2>/dev/null
  printf 'OMSC01' | dd of="$TMP/test.omp" bs=1 seek=0 conv=notrunc 2>/dev/null
  printf '10CSMO' | dd of="$TMP/test.omp" bs=1 seek=42 conv=notrunc 2>/dev/null

  # Two distinct valid 67-bit LABS sequences (merit factor > 1.0 -> SCORE_Q32 > 10000)
  printf '++-++---+---++++-+--++-+--+-+-++---+-++-+-+---+--++---+-++-+---+-++\n' > "$TMP/w1.wit"
  printf '+-+++--++---+-+-+--+---++++-++--+-+-++---+-++-+-+---+--++---+-++-++\n' > "$TMP/w2.wit"
  printf 'INVALID\n' > "$TMP/w_bad.wit"

  "$BM" issue 2001 2 1000 100 5000 5 "$VER" "$SHARD" "$SEED" "$TMP/m.ombn"
  "$BM" verify "$TMP/m.ombn"

  # 1-bit manifest tamper -> rc=61
  cp "$TMP/m.ombn" "$TMP/m_bad.ombn"
  printf '\377' | dd of="$TMP/m_bad.ombn" bs=1 seek=100 conv=notrunc 2>/dev/null
  set +e
  "$BM" verify "$TMP/m_bad.ombn"
  RC_MTAMP=$?
  set -e
  echo "NEG_CTRL_MANIFEST_TAMPER_RC=$RC_MTAMP"
  test "$RC_MTAMP" = "61"

  # Valid settle -> creates exact 32,896 B OMER01 ledger
  "$BM" settle "$TMP/m.ombn" "$VER" "$SHARD" "$TMP/test.omp" "$TMP/w1.wit" 0 "$TMP/ledger.omer" "$SEED" "$TMP/rcpt1.log"
  LSZ=$(wc -c < "$TMP/ledger.omer" | tr -d ' ')
  echo "OMER01_SIZE_AFTER_SETTLE1=$LSZ"
  test "$LSZ" = "32896"

  # Immediate replay -> rc=49
  set +e
  "$BM" settle "$TMP/m.ombn" "$VER" "$SHARD" "$TMP/test.omp" "$TMP/w1.wit" 1 "$TMP/ledger.omer" "$SEED" "$TMP/rcpt_rep1.log"
  RC_REP1=$?
  set -e
  echo "NEG_CTRL_REPLAY_ACTIVE_RC=$RC_REP1"
  test "$RC_REP1" = "49"

  # Explicit epoch rollover -> size remains 32,896 B -> delayed cross-epoch replay MUST STILL FAIL rc=49!
  "$BM" rotate-epoch "$TMP/ledger.omer"
  LSZ2=$(wc -c < "$TMP/ledger.omer" | tr -d ' ')
  echo "OMER01_SIZE_AFTER_ROTATE=$LSZ2"
  test "$LSZ2" = "32896"

  set +e
  "$BM" settle "$TMP/m.ombn" "$VER" "$SHARD" "$TMP/test.omp" "$TMP/w1.wit" 1 "$TMP/ledger.omer" "$SEED" "$TMP/rcpt_rep2.log"
  RC_REP2=$?
  set -e
  echo "NEG_CTRL_REPLAY_CROSS_EPOCH_RC=$RC_REP2"
  test "$RC_REP2" = "49"

  # Fresh witness settles cleanly in epoch 2 -> size remains 32,896 B
  "$BM" settle "$TMP/m.ombn" "$VER" "$SHARD" "$TMP/test.omp" "$TMP/w2.wit" 1 "$TMP/ledger.omer" "$SEED" "$TMP/rcpt2.log"
  LSZ3=$(wc -c < "$TMP/ledger.omer" | tr -d ' ')
  echo "OMER01_SIZE_AFTER_SETTLE2=$LSZ3"
  test "$LSZ3" = "32896"

  # 1-bit OMER01 ledger tamper -> rc=61
  cp "$TMP/ledger.omer" "$TMP/ledger_bad.omer"
  printf '\377' | dd of="$TMP/ledger_bad.omer" bs=1 seek=200 conv=notrunc 2>/dev/null
  set +e
  "$BM" settle "$TMP/m.ombn" "$VER" "$SHARD" "$TMP/test.omp" "$TMP/w2.wit" 2 "$TMP/ledger_bad.omer" "$SEED" "$TMP/rcpt_bad.log"
  RC_LTAMP=$?
  set -e
  echo "NEG_CTRL_OMER01_TAMPER_RC=$RC_LTAMP"
  test "$RC_LTAMP" = "61"

  # Pinned verifier SHA-256 mismatch -> rc=62
  set +e
  "$BM" settle "$TMP/m.ombn" "$VER_OTHER" "$SHARD" "$TMP/test.omp" "$TMP/w2.wit" 2 "$TMP/ledger.omer" "$SEED" "$TMP/rcpt_vbad.log"
  RC_VBAD=$?
  set -e
  echo "NEG_CTRL_VERIFIER_SHA_RC=$RC_VBAD"
  test "$RC_VBAD" = "62"

  # Sandboxed verifier non-zero exit -> rc=63
  set +e
  "$BM" settle "$TMP/m.ombn" "$VER" "$SHARD" "$TMP/test.omp" "$TMP/w_bad.wit" 2 "$TMP/ledger.omer" "$SEED" "$TMP/rcpt_vfail.log"
  RC_VFAIL=$?
  set -e
  echo "NEG_CTRL_VERIFIER_EXEC_RC=$RC_VFAIL"
  test "$RC_VFAIL" = "63"

  # Max settlements exhausted -> rc=44
  set +e
  "$BM" settle "$TMP/m.ombn" "$VER" "$SHARD" "$TMP/test.omp" "$TMP/w2.wit" 5 "$TMP/ledger.omer" "$SEED" "$TMP/rcpt_cap.log"
  RC_CAP=$?
  set -e
  echo "NEG_CTRL_MAX_SETTLEMENTS_RC=$RC_CAP"
  test "$RC_CAP" = "44"

  # OMFN03 Stage 2 sandbox-verify (RLIMIT_FSIZE=0, RLIMIT_CORE=0, RLIMIT_CPU=5, maps_rwx=0)
  "$FN" sandbox-verify "$VER" "$SHARD" "$TMP/w1.wit"

  # OMFN03 10,000-packet flood-test + OMQT01 quarantine verification (clean rc=0, 1-bit tamper rc=61)
  "$FN" flood-test 10000 512 "$TMP/q.omqt" | tee "$TMP/flood.out"
  QPK=$(awk '/^OMQT01_ISSUED/{for(i=1;i<=NF;i++) if($i ~ /^pk=/){sub(/^pk=/,"",$i); print $i}}' "$TMP/flood.out")
  "$FN" verify-quarantine "$TMP/q.omqt" "$QPK"
  cp "$TMP/q.omqt" "$TMP/q_bad.omqt"
  printf '\125' | dd of="$TMP/q_bad.omqt" bs=1 seek=12 conv=notrunc 2>/dev/null
  set +e
  "$FN" verify-quarantine "$TMP/q_bad.omqt" "$QPK"
  RC_QTAMP=$?
  set -e
  echo "NEG_CTRL_OMQT01_TAMPER_RC=$RC_QTAMP"
  test "$RC_QTAMP" = "61"
fi

echo "=== GATE_RUNG2_BOUNTY_OMBN01_V3: ALL PASS ==="
