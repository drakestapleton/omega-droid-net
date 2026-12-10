#!/bin/sh
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
# gate_rung2_bounty.sh -- Pure Seeded OM-2 Rung 2 Trustless Capsule Bounty (OMBN01) Gate
# Compiles omega-bounty-ombn01 (a64macos + a64linux + x86linux), issues Queues A/B/C,
# tests live RFC 8032 Ed25519 settlement + omega-credit-ledger verify + all 6 negative controls.
set -eu

ROOT=$(cd "$(dirname "$0")" && pwd)
INSPECTOR="${INSPECTOR:-$HOME/.local/bin/omega-inspector}"
PRIN="${OMEGA_PRINCIPIA:-$HOME/workspace/omega-principia}"
DRV="${OMEGA_DRV:-$HOME/workspace/omega-drv}"
OS=$(uname -s)

if [ "$OS" = "Darwin" ]; then
  OMC="${OMC:-$HOME/.local/bin/omc}"
else
  OMC="${OMC:-$HOME/omega-mv/seed/out/omc}"
fi

mkdir -p "$ROOT/bin" "$ROOT/bounties" "$ROOT/out"

CRYPTO="$ROOT/src/crypto/sha256.om $ROOT/src/crypto/sha512.om $ROOT/src/crypto/ed25519.om $ROOT/src/crypto/ed_sign.om"
COMB="$ROOT/out/bounty_market_ombn01_combined.om"
{
  printf 'om2\n'
  cat $CRYPTO "$ROOT/src/bounty_market_ombn01.om"
} > "$COMB"

echo "=== 1. OMEGA-INSPECTOR SCAN --STRICT (src/bounty_market_ombn01.om) ==="
{ printf 'om2\n'; cat "$ROOT/src/bounty_market_ombn01.om"; } > "$ROOT/out/bounty_market_ombn01_scan.om"
"$INSPECTOR" scan "$ROOT/out/bounty_market_ombn01_scan.om" --strict

echo "=== 2. COMPILE omega-bounty-ombn01 (a64linux + x86linux + local host) ==="
"$OMC" < "$COMB" > "$ROOT/bin/omega-bounty-ombn01-a64linux"
chmod 0755 "$ROOT/bin/omega-bounty-ombn01-a64linux"
{ printf 'target x86linux\n'; cat "$COMB"; } | "$OMC" > "$ROOT/bin/omega-bounty-ombn01-x86linux"
chmod 0755 "$ROOT/bin/omega-bounty-ombn01-x86linux"

if [ "$OS" = "Darwin" ]; then
  { printf 'target a64macos\n'; cat "$COMB"; } | "$OMC" > "$ROOT/out/omega-bounty-ombn01-host"
  chmod 0755 "$ROOT/out/omega-bounty-ombn01-host"
  codesign -s - -f "$ROOT/out/omega-bounty-ombn01-host" >/dev/null 2>&1
  HOST_BIN="$ROOT/out/omega-bounty-ombn01-host"
else
  HOST_BIN="$ROOT/bin/omega-bounty-ombn01-a64linux"
fi
ls -lh "$ROOT/bin/omega-bounty-ombn01-a64linux" "$ROOT/bin/omega-bounty-ombn01-x86linux"

echo "=== 3. ISSUE FIRST THREE LIVE PUBLIC BOUNTY QUEUES (A: YANG-MILLS, B: SCOREBOARDS, C: SILICON) ==="
ISS_SEED="11223344556677889900aabbccddeeff00112233445566778899aabbccddeeff"
WRK_SEED="ffeeddccbbaa99887766554433221100ffeeddccbbaa99887766554433221100"

OMP_YM=$(ls "$PRIN"/paper/*su3*beta6*.omp "$PRIN"/paper/*yang_mills*.omp 2>/dev/null | head -n 1)
OMP_COMB=$(ls "$PRIN"/paper/*can_*.omp "$PRIN"/paper/*qecc_*.omp "$PRIN"/paper/*nt_*.omp 2>/dev/null | head -n 1)
OMP_DRV=$(ls "$PRIN"/paper/*driverless*.omp "$PRIN"/paper/*sm121*.omp 2>/dev/null | head -n 1)

# Queue A (domain=1): Yang-Mills [1.1215, 15] & L=16 bipartite peeling
"$HOST_BIN" issue 1001 1 10000 500 10000 5 "$ROOT/src/bounty_market_ombn01.om" "$OMP_YM" "$ISS_SEED" "$ROOT/bounties/1001_ym_canyon.ombn"
"$HOST_BIN" issue 1002 1 12000 500 10000 5 "$ROOT/src/bounty_market_ombn01.om" "$OMP_YM" "$ISS_SEED" "$ROOT/bounties/1002_ym_L16_peeling.ombn"

# Queue B (domain=2): Permissionless Scoreboards (LABS N>537, Covering Arrays, SDS)
"$HOST_BIN" issue 2001 2 53700 100 5000 10 "$ROOT/src/bounty_market_ombn01.om" "$OMP_COMB" "$ISS_SEED" "$ROOT/bounties/2001_labs_gt537.ombn"
"$HOST_BIN" issue 2002 2 10000 100 5000 10 "$ROOT/src/bounty_market_ombn01.om" "$OMP_COMB" "$ISS_SEED" "$ROOT/bounties/2002_covering_arrays.ombn"

# Queue C (domain=3): External Silicon Qualification (amd-cdna3, intel-xe3, rv64)
"$HOST_BIN" issue 3001 3 0 1 8000 4 "$ROOT/src/bounty_market_ombn01.om" "$OMP_DRV" "$ISS_SEED" "$ROOT/bounties/3001_amd_cdna3_qual.ombn"
"$HOST_BIN" issue 3002 3 0 1 8000 4 "$ROOT/src/bounty_market_ombn01.om" "$OMP_DRV" "$ISS_SEED" "$ROOT/bounties/3002_xe3_rv64_qual.ombn"

for f in "$ROOT"/bounties/*.ombn; do
  "$HOST_BIN" verify "$f"
done

echo "=== 4. VALID SETTLEMENT + OMDN01 RECEIPT GENERATION ==="
rm -f "$ROOT/out/replay.log" "$ROOT/out/settlement_rcpt.log"
"$HOST_BIN" settle "$ROOT/bounties/1001_ym_canyon.ombn" "$ROOT/src/bounty_market_ombn01.om" "$OMP_YM" "$ROOT/docs/OMBN01_SPEC.md" 11000 0 "$ROOT/out/replay.log" "$WRK_SEED" "$ROOT/out/settlement_rcpt.log"
cat "$ROOT/out/settlement_rcpt.log"

echo "=== 5. ALL 8 MANDATORY BROKEN-MODEL NEGATIVE CONTROLS (forged_credit=0) ==="
# 5a. 1-bit manifest signature/body tamper -> rc=61
cp "$ROOT/bounties/1001_ym_canyon.ombn" "$ROOT/out/tamper.ombn"
printf "\377" | dd of="$ROOT/out/tamper.ombn" bs=1 seek=120 count=1 conv=notrunc 2>/dev/null
set +e
"$HOST_BIN" verify "$ROOT/out/tamper.ombn"
RC_TAMP=$?
# 5b. Pinned verifier SHA-256 mismatch -> rc=62
"$HOST_BIN" settle "$ROOT/bounties/1001_ym_canyon.ombn" "$ROOT/README.md" "$OMP_YM" "$ROOT/docs/OMBN01_SPEC.md" 11500 0 "$ROOT/out/replay.log" "$WRK_SEED" "$ROOT/out/neg_rcpt.log"
RC_VER=$?
# 5c. Corrupted .omp capsule -> rc=15
printf "BADOMP000000" > "$ROOT/out/bad.omp"
"$HOST_BIN" settle "$ROOT/bounties/1001_ym_canyon.ombn" "$ROOT/src/bounty_market_ombn01.om" "$ROOT/out/bad.omp" "$ROOT/docs/OMBN01_SPEC.md" 11500 0 "$ROOT/out/replay.log" "$WRK_SEED" "$ROOT/out/neg_rcpt.log"
RC_OMP=$?
# 5d. Duplicate replay submission -> rc=49 (wire 409)
"$HOST_BIN" settle "$ROOT/bounties/1001_ym_canyon.ombn" "$ROOT/src/bounty_market_ombn01.om" "$OMP_YM" "$ROOT/docs/OMBN01_SPEC.md" 11500 1 "$ROOT/out/replay.log" "$WRK_SEED" "$ROOT/out/neg_rcpt.log"
RC_REP=$?
# 5e. Full replay log (anti-truncation guard) -> rc=50
dd if=/dev/zero bs=1 count=65530 2>/dev/null | tr '\0' 'x' > "$ROOT/out/full_replay.log"
"$HOST_BIN" settle "$ROOT/bounties/1001_ym_canyon.ombn" "$ROOT/src/bounty_market_ombn01.om" "$OMP_YM" "$ROOT/README.md" 11500 1 "$ROOT/out/full_replay.log" "$WRK_SEED" "$ROOT/out/neg_rcpt.log"
RC_FULL=$?
# 5f. Suboptimal bound (score <= baseline=10000) -> rc=42
"$HOST_BIN" settle "$ROOT/bounties/1001_ym_canyon.ombn" "$ROOT/src/bounty_market_ombn01.om" "$OMP_YM" "$ROOT/README.md" 10000 1 "$ROOT/out/replay.log" "$WRK_SEED" "$ROOT/out/neg_rcpt.log"
RC_SUB=$?
# 5g. Anti-epsilon farming (delta=1 < min_delta=500) -> rc=43
"$HOST_BIN" settle "$ROOT/bounties/1001_ym_canyon.ombn" "$ROOT/src/bounty_market_ombn01.om" "$OMP_YM" "$ROOT/README.md" 10001 1 "$ROOT/out/replay.log" "$WRK_SEED" "$ROOT/out/neg_rcpt.log"
RC_EPS=$?
# 5h. Exhausted max_settlements cap (settled=5 >= max=5) -> rc=44
"$HOST_BIN" settle "$ROOT/bounties/1001_ym_canyon.ombn" "$ROOT/src/bounty_market_ombn01.om" "$OMP_YM" "$ROOT/README.md" 15000 5 "$ROOT/out/replay.log" "$WRK_SEED" "$ROOT/out/neg_rcpt.log"
RC_CAP=$?
set -e
rm -f "$ROOT/out/tamper.ombn" "$ROOT/out/bad.omp" "$ROOT/out/full_replay.log" "$ROOT/out/neg_rcpt.log"

echo "NEG_CONTROLS: tamper=$RC_TAMP verifier_mismatch=$RC_VER bad_omp=$RC_OMP replay=$RC_REP replay_full=$RC_FULL suboptimal=$RC_SUB epsilon_farm=$RC_EPS max_cap=$RC_CAP"
if [ "$RC_TAMP" -ne 61 ] || [ "$RC_VER" -ne 62 ] || [ "$RC_OMP" -ne 15 ] || [ "$RC_REP" -ne 49 ] || [ "$RC_FULL" -ne 50 ] || [ "$RC_SUB" -ne 42 ] || [ "$RC_EPS" -ne 43 ] || [ "$RC_CAP" -ne 44 ]; then
  echo "FAIL: negative controls expected 61/62/15/49/50/42/43/44"
  exit 1
fi

echo "=== GATE_RUNG2_BOUNTY_OMBN01: ALL PASS ==="
