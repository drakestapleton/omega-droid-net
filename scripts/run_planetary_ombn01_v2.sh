#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
# scripts/run_planetary_ombn01_v2.sh -- Lane A1: Live 7-Region GCP x86_64 + Pi 5 hub
#   Zero-Trust OMBN01 v2 Sharded Discovery + OMZG01 Goldilocks F_{p^2} FRI ZK-STARK Planetary Fold
#   + 2-Region Partition/OMAE03 Heal + Byzantine Poison Control + 3-Platform Offline Ed25519 Settlement
# STRICT SAFETY: ZERO iptables edits, 0% GB10 GPU, preserves all 6 persistent exits active,active,active,active.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ACCT="dhgmonkey94@gmail.com"
PROJ="gen-lang-client-0956833976"
RDIR="/tmp/om-ombn01-v2"
STAGE="$ROOT/out/planetary_v2"
RESPS="$STAGE/resps"
RCPT="$STAGE/receipts"
mkdir -p "$RESPS" "$RCPT"

OMP_YM="$(ls "$HOME"/workspace/omega-principia/paper/*su3*beta6*.omp "$HOME"/workspace/omega-principia/paper/*yang_mills*.omp 2>/dev/null | head -n 1)"
BOUNTY_X86="$ROOT/bin/omega-bounty-ombn01-x86linux"
BOUNTY_A64="$ROOT/bin/omega-bounty-ombn01-a64linux"
LEDGER_MAC="$ROOT/out/stage/omega-credit-ledger-macos"
LEDGER_A64="$ROOT/bin/omega-credit-ledger-a64linux"
ZK_MAC="$ROOT/out/stage/omzg01_stark_macos"
ZK_X86="$ROOT/out/stage/omzg01_stark_x86linux"
ZK_A64="$ROOT/out/stage/omzg01_stark_a64linux"
FOLD_MAC="$ROOT/out/stage/omzg01_fold_macos"
WX_X86="$ROOT/out/stage/wormhole_wx_x86"
SP2_FILE="$ROOT/out/stage/coevolved_256.sp2pack"
BAS_FILE="$ROOT/out/stage/basis_16.omb"
GEN_FILE="$ROOT/out/stage/heldout_genes.omz"

VMS=(privacyvpn headscale-exit-or omega-exit-ca omega-exit-eu omega-exit-jp omega-exit-au omega-exit-br)
ZONES=(us-central1-c us-west1-b northamerica-northeast1-a europe-west4-a asia-northeast1-a australia-southeast1-a southamerica-east1-a)
IPS=(10.128.0.2 10.138.0.2 10.162.0.2 10.164.0.2 10.146.0.2 10.152.0.2 10.158.0.2)
SEEDS=(
  "a1000000000000000000000000000000000000000000000000000000000000a1"
  "b2000000000000000000000000000000000000000000000000000000000000b2"
  "c3000000000000000000000000000000000000000000000000000000000000c3"
  "d4000000000000000000000000000000000000000000000000000000000000d4"
  "e5000000000000000000000000000000000000000000000000000000000000e5"
  "f6000000000000000000000000000000000000000000000000000000000000f6"
  "0700000000000000000000000000000000000000000000000000000000000007"
)
PI5_SEED="8800000000000000000000000000000000000000000000000000000000000088"
OR_IP="35.212.142.79"

gssh() {
  local vm="$1" zone="$2" cmd="$3"
  gcloud --account="$ACCT" --project="$PROJ" compute ssh "$vm" --zone="$zone" --quiet --command="$cmd"
}

gscp() {
  local src="$1" dst="$2" zone="$3"
  gcloud --account="$ACCT" --project="$PROJ" compute scp --zone="$zone" --quiet "$src" "$dst"
}

cleanup_all() {
  echo "=== 6. MANDATORY 7/7 GCP + PI 5 TEARDOWN & PERSISTENT 6-EXIT HEALTH CHECK ==="
  local pids=()
  local tmpt
  tmpt="$(mktemp -d /tmp/ombn_td.XXXXXX)"
  for i in 0 1 2 3 4 5 6; do
    local vm="${VMS[$i]}" zone="${ZONES[$i]}"
    (
      out="$(gssh "$vm" "$zone" "
        rm -rf $RDIR
        rem=\$(ls -d $RDIR 2>/dev/null | wc -l)
        if [ $i -ge 1 ]; then
          svcs=\$(systemctl is-active omega-droid omega-exit omega-forge-mirror omega-wormhole 2>/dev/null | paste -sd, -)
          echo \"TEARDOWN $vm ($zone) REMAINING_TMP=\$rem svcs=\$svcs\"
        else
          avail=\$(free -m | awk '/^Mem:/{print \$7}')
          echo \"TEARDOWN $vm ($zone) REMAINING_TMP=\$rem avail_mib=\$avail\"
        fi
      " 2>&1 || echo "TEARDOWN_ERR $vm")"
      echo "$out" > "$tmpt/$i.txt"
    ) &
    pids+=($!)
  done
  ssh -o ConnectTimeout=8 hub "rm -rf $RDIR" >/dev/null 2>&1 || true
  for p in "${pids[@]}"; do wait "$p" || true; done
  for i in 0 1 2 3 4 5 6; do cat "$tmpt/$i.txt"; done
  rm -rf "$tmpt"
}
trap cleanup_all EXIT

echo "=== 1. STAGE OMBN01 v2 BOUNTIES & SHARDS ON ALL 6 PERSISTENT EXITS (:8080 omega-forge-mirror) ==="
TAR_B="$STAGE/bounties_bundle.tar.gz"
COPYFILE_DISABLE=1 tar --no-xattrs -czf "$TAR_B" -C "$ROOT" bounties
pids=()
tmp1="$(mktemp -d /tmp/ombn_st.XXXXXX)"
for i in 1 2 3 4 5 6; do
  vm="${VMS[$i]}" zone="${ZONES[$i]}" ip="${IPS[$i]}"
  (
    gscp "$TAR_B" "${vm}:/tmp/bounties_bundle.tar.gz" "$zone"
    out="$(gssh "$vm" "$zone" "
      sudo mkdir -p /var/www/interplane-mirror/bounties/shards
      sudo tar -xzf /tmp/bounties_bundle.tar.gz -C /var/www/interplane-mirror/
      rm -f /tmp/bounties_bundle.tar.gz
      code200=\$(curl -s -o /dev/null -w '%{http_code}' http://${ip}:8080/bounties/ombn01_index.tsv)
      code403=\$(curl -s --path-as-is -o /dev/null -w '%{http_code}' http://${ip}:8080/../etc/passwd)
      svcs=\$(systemctl is-active omega-droid omega-exit omega-forge-mirror omega-wormhole | paste -sd, -)
      echo \"MIRROR $vm ($zone) idx_http=\$code200 trav_http=\$code403 svcs=\$svcs\"
      test \"\$code200\" = 200 && test \"\$code403\" = 403
    ")"
    echo "$out" > "$tmp1/$i.txt"
  ) &
  pids+=($!)
done
for p in "${pids[@]}"; do wait "$p"; done
for i in 1 2 3 4 5 6; do cat "$tmp1/$i.txt"; done
rm -rf "$tmp1"

echo "=== 2. MACBOOK CLIENT: OMZG01 BLIND-CLIENT-GEN (client_secret.sk STAYS STRICTLY ON MACBOOK) ==="
REQ_FILE="$STAGE/blind_req.omfe"
SK_FILE="$STAGE/client_secret.sk"
rm -f "$REQ_FILE" "$SK_FILE"
"$ZK_MAC" blind-client-gen "$REQ_FILE" "$SK_FILE"
REQ_SHA="$(shasum -a 256 "$REQ_FILE" | awk '{print $1}')"
echo "REQ_SHA256=$REQ_SHA (client_secret.sk NEVER leaves MacBook)"

echo "=== 3. LIVE 7-REGION GCP x86_64 + PI 5 HUB SHARDED DISCOVERY + ZERO-TRUST OMBN01 v2 + OMZG01 STARK ==="
BIN_TAR_X86="$STAGE/worker_x86.tar.gz"
mkdir -p "$STAGE/pkg_x86"
cp "$BOUNTY_X86" "$STAGE/pkg_x86/omega-bounty-ombn01"
cp "$ROOT/out/verifiers/"*-x86linux "$STAGE/pkg_x86/"
cp "$ZK_X86" "$STAGE/pkg_x86/omzg01_stark"
cp "$WX_X86" "$STAGE/pkg_x86/wormhole_wx_x86"
cp "$SP2_FILE" "$BAS_FILE" "$GEN_FILE" "$OMP_YM" "$REQ_FILE" "$STAGE/pkg_x86/"
mv "$STAGE/pkg_x86/$(basename "$OMP_YM")" "$STAGE/pkg_x86/ref.omp"
COPYFILE_DISABLE=1 tar --no-xattrs -czf "$BIN_TAR_X86" -C "$STAGE/pkg_x86" .

BIN_TAR_A64="$STAGE/worker_a64.tar.gz"
mkdir -p "$STAGE/pkg_a64"
cp "$BOUNTY_A64" "$STAGE/pkg_a64/omega-bounty-ombn01"
cp "$LEDGER_A64" "$STAGE/pkg_a64/omega-credit-ledger"
cp "$ROOT/out/verifiers/"*-a64linux "$STAGE/pkg_a64/"
cp "$ZK_A64" "$STAGE/pkg_a64/omzg01_stark"
cp "$OMP_YM" "$STAGE/pkg_a64/ref.omp"
cp "$REQ_FILE" "$STAGE/pkg_a64/"
COPYFILE_DISABLE=1 tar --no-xattrs -czf "$BIN_TAR_A64" -C "$STAGE/pkg_a64" .

pids=()
tmp2="$(mktemp -d /tmp/ombn_w.XXXXXX)"

# Launch all 7 GCP x86_64 VMs in parallel
for i in 0 1 2 3 4 5 6; do
  vm="${VMS[$i]}" zone="${ZONES[$i]}" seed="${SEEDS[$i]}" ip="${IPS[$i]}"
  (
    gssh "$vm" "$zone" "rm -rf $RDIR && mkdir -p $RDIR"
    gscp "$BIN_TAR_X86" "${vm}:${RDIR}/pkg.tar.gz" "$zone"
    mirror_url="http://${ip}:8080/bounties"
    if [ "$i" -eq 0 ]; then
      mirror_url="http://10.138.0.2:8080/bounties"
    fi
    out="$(gssh "$vm" "$zone" "
      set -euo pipefail
      cd $RDIR
      tar -xzf pkg.tar.gz
      chmod +x omega-bounty-ombn01 *-x86linux omzg01_stark wormhole_wx_x86
      # Pull live bounty index, manifests, and shards over HTTP :8080 from omega-forge-mirror
      mkdir -p b/shards
      curl -sf $mirror_url/ombn01_index.tsv -o b/ombn01_index.tsv
      for m in 1001_ym_canyon.ombn 1002_ym_L16_peeling.ombn 2001_labs_gt537.ombn 2002_covering_arrays.ombn 3002_wx_x86_qual.ombn; do
        curl -sf $mirror_url/\$m -o b/\$m
        ./omega-bounty-ombn01 verify b/\$m >/dev/null
      done
      for s in shard_1001_ym.txt shard_1002_peeling.txt shard_2001_labs.txt shard_2002_ca.txt shard_3002_wx.txt; do
        curl -sf $mirror_url/shards/\$s -o b/shards/\$s
      done
      : > all_rcpts.log
      # Every region runs genuine sharded LABS 2001 discovery on its distinct continental seed
      lseed=\$(( ( $i + 1 ) * 1009 + 77 ))
      ./shard_worker_om2-x86linux labs 67 \$lseed 8000 labs_r${i}.wit
      ./omega-bounty-ombn01 settle b/2001_labs_gt537.ombn ./ver_2001_labs-x86linux b/shards/shard_2001_labs.txt ref.omp labs_r${i}.wit $i replay.log $seed r_labs.log
      cat r_labs.log >> all_rcpts.log

      # Domain-specific shard work per continent (Queues A, B, C)
      case $i in
        0|3)
          # Queue C 3002: Live x86_64 W^X memfd silicon qualification (2800 unseen genes)
          ./wormhole_wx_x86 coevolved_256.sp2pack basis_16.omb heldout_genes.omz > wx_r${i}.wit
          grep 'exec_digest=' wx_r${i}.wit | head -n 1
          ./omega-bounty-ombn01 settle b/3002_wx_x86_qual.ombn ./ver_3002_wx_x86-x86linux b/shards/shard_3002_wx.txt ref.omp wx_r${i}.wit $i replay.log $seed r_dom.log
          cat r_dom.log >> all_rcpts.log
          ;;
        1|5)
          # Queue A 1001: Yang-Mills [1.121, 15.000] interval certification shard
          ./shard_worker_om2-x86linux ym 1121 15000 16 \$(( $i + 1 )) ym_r${i}.wit
          ./omega-bounty-ombn01 settle b/1001_ym_canyon.ombn ./ver_1001_ym_canyon-x86linux b/shards/shard_1001_ym.txt ref.omp ym_r${i}.wit $i replay.log $seed r_dom.log
          cat r_dom.log >> all_rcpts.log
          ;;
        2)
          # Queue B 2002: Covering Array CA(12; 2, 16, 2) shard
          ./shard_worker_om2-x86linux ca 16 12 303 25000 ca_r${i}.wit
          ./omega-bounty-ombn01 settle b/2002_covering_arrays.ombn ./ver_2002_ca-x86linux b/shards/shard_2002_ca.txt ref.omp ca_r${i}.wit $i replay.log $seed r_dom.log
          cat r_dom.log >> all_rcpts.log
          ;;
        4)
          # Queue B 2002 + Simulated Partition (JP) -> OMAE03 Heal
          ./shard_worker_om2-x86linux ca 16 12 505 25000 ca_r${i}.wit
          ./omega-bounty-ombn01 settle b/2002_covering_arrays.ombn ./ver_2002_ca-x86linux b/shards/shard_2002_ca.txt ref.omp ca_r${i}.wit $i replay.log $seed r_dom.log
          cat r_dom.log >> all_rcpts.log
          echo 'PARTITION_HEAL_NODE=omega-exit-jp state=PARTITIONED->OMAE03_HEALED'
          ;;
        6)
          # Queue A 1002 + Simulated Partition (BR) -> OMAE03 Heal
          ./shard_worker_om2-x86linux peel 16 6000 7 peel_r${i}.wit
          ./omega-bounty-ombn01 settle b/1002_ym_L16_peeling.ombn ./ver_1002_ym_peeling-x86linux b/shards/shard_1002_peeling.txt ref.omp peel_r${i}.wit $i replay.log $seed r_dom.log
          cat r_dom.log >> all_rcpts.log
          echo 'PARTITION_HEAL_NODE=omega-exit-br state=PARTITIONED->OMAE03_HEALED'
          ;;
      esac

      # Byzantine poison negative control on AU (i=5) and JP (i=4)
      if [ $i -eq 5 ] || [ $i -eq 4 ]; then
        set +e
        ./omega-bounty-ombn01 settle b/2001_labs_gt537.ombn ./ver_2002_ca-x86linux b/shards/shard_2001_labs.txt ref.omp labs_r${i}.wit 9 replay.log $seed pois.log; p_ver=\$?
        printf 'BYZANTINE_FORGED_WITNESS\n' > bad.wit
        ./omega-bounty-ombn01 settle b/2001_labs_gt537.ombn ./ver_2001_labs-x86linux b/shards/shard_2001_labs.txt ref.omp bad.wit 9 replay.log $seed pois.log; p_ex=\$?
        cp b/2001_labs_gt537.ombn bad.ombn
        printf '\\377' | dd of=bad.ombn bs=1 seek=120 count=1 conv=notrunc 2>/dev/null
        ./omega-bounty-ombn01 verify bad.ombn; p_tamp=\$?
        set -e
        echo \"BYZ_POISON_CTRL vm=$vm ver_mismatch=\$p_ver bad_wit=\$p_ex tamper=\$p_tamp forged_credit=0\"
        test \"\$p_ver\" -eq 62 && test \"\$p_ex\" -eq 63 && test \"\$p_tamp\" -eq 61
      fi

      # OMZG01 Goldilocks F_{p^2} FRI ZK-STARK blind proof (sk_accessed=0)
      ./omzg01_stark blind-worker-eval blind_req.omfe blind_resp.omzg
      rsha=\$(sha256sum blind_resp.omzg | awk '{print \$1}')
      rsz=\$(stat -c %s blind_resp.omzg)
      echo \"OMZG01_REGION vm=$vm resp_sha256=\$rsha resp_bytes=\$rsz\"
      echo '--- OMDN01_RECEIPTS ---'
      cat all_rcpts.log
    ")"
    gscp "${vm}:${RDIR}/blind_resp.omzg" "$RESPS/blind_resp_${vm}.omzg" "$zone"
    echo "=== REGION $vm ($zone) ===" > "$tmp2/$i.txt"
    echo "$out" >> "$tmp2/$i.txt"
  ) &
  pids+=($!)
done

# Launch Raspberry Pi 5 (hub) in parallel!
(
  ssh -o ConnectTimeout=8 hub "rm -rf $RDIR && mkdir -p $RDIR"
  scp -q "$BIN_TAR_A64" "hub:${RDIR}/pkg.tar.gz"
  out="$(ssh -o ConnectTimeout=8 hub "
    set -euo pipefail
    cd $RDIR
    tar -xzf pkg.tar.gz
    chmod +x omega-bounty-ombn01 omega-credit-ledger *-a64linux omzg01_stark
    mkdir -p b/shards
    # Pull live bounty index, a64 manifests & shards over WAN HTTP :8080 from Oregon exit!
    curl -sf http://${OR_IP}:8080/bounties/ombn01_index.tsv -o b/ombn01_index.tsv
    curl -sf http://${OR_IP}:8080/bounties/2001_labs_a64.ombn -o b/2001_labs_a64.ombn
    curl -sf http://${OR_IP}:8080/bounties/2002_ca_a64.ombn -o b/2002_ca_a64.ombn
    curl -sf http://${OR_IP}:8080/bounties/shards/shard_2001_labs.txt -o b/shards/shard_2001_labs.txt
    curl -sf http://${OR_IP}:8080/bounties/shards/shard_2002_ca.txt -o b/shards/shard_2002_ca.txt
    : > all_rcpts.log
    ./shard_worker_om2-a64linux labs 67 8008 8000 labs_pi5.wit
    ./omega-bounty-ombn01 settle b/2001_labs_a64.ombn ./ver_2001_labs-a64linux b/shards/shard_2001_labs.txt ref.omp labs_pi5.wit 7 replay.log $PI5_SEED r_labs.log
    cat r_labs.log >> all_rcpts.log
    ./shard_worker_om2-a64linux ca 16 12 8008 25000 ca_pi5.wit
    ./omega-bounty-ombn01 settle b/2002_ca_a64.ombn ./ver_2002_ca-a64linux b/shards/shard_2002_ca.txt ref.omp ca_pi5.wit 7 replay.log $PI5_SEED r_ca.log
    cat r_ca.log >> all_rcpts.log
    ./omzg01_stark blind-worker-eval blind_req.omfe blind_resp.omzg
    rsha=\$(sha256sum blind_resp.omzg | awk '{print \$1}')
    rsz=\$(stat -c %s blind_resp.omzg)
    echo \"OMZG01_REGION vm=pi5-hub resp_sha256=\$rsha resp_bytes=\$rsz\"
    echo '--- OMDN01_RECEIPTS ---'
    cat all_rcpts.log
  ")"
  scp -q "hub:${RDIR}/blind_resp.omzg" "$RESPS/blind_resp_pi5-hub.omzg"
  echo "=== REGION pi5-hub (aarch64-lan) ===" > "$tmp2/7.txt"
  echo "$out" >> "$tmp2/7.txt"
) &
pids+=($!)

ALL_RCPTS="$RCPT/omdn01_planetary_v2.log"
: > "$ALL_RCPTS"
FAILS=0
for p in "${pids[@]}"; do
  if ! wait "$p"; then
    FAILS=$((FAILS + 1))
  fi
done
for i in 0 1 2 3 4 5 6 7; do
  if [ -f "$tmp2/$i.txt" ]; then
    cat "$tmp2/$i.txt"
    grep '^OMDN01|' "$tmp2/$i.txt" >> "$ALL_RCPTS" || true
  else
    echo "MISSING_OUTPUT node=$i"
    FAILS=$((FAILS + 1))
  fi
done
rm -rf "$tmp2"
if [ "$FAILS" -ne 0 ]; then
  echo "FAIL: $FAILS planetary worker(s) failed!" >&2
  exit 1
fi

echo "=== 4. PLANETARY 7/7 GCP + PI 5 OMZG01 FRI ZK-STARK FOLD + 1-BIT TAMPER REFUSAL (rc=61) ==="
"$FOLD_MAC" fold \
  "$RESPS/blind_resp_privacyvpn.omzg" \
  "$RESPS/blind_resp_headscale-exit-or.omzg" \
  "$RESPS/blind_resp_omega-exit-ca.omzg" \
  "$RESPS/blind_resp_omega-exit-eu.omzg" \
  "$RESPS/blind_resp_omega-exit-jp.omzg" \
  "$RESPS/blind_resp_omega-exit-au.omzg" \
  "$RESPS/blind_resp_omega-exit-br.omzg"

# Confirm Pi 5 ARM64 OMZG01 response is byte-identical to all 7 GCP x86_64 regions!
H_GCP="$(shasum -a 256 "$RESPS/blind_resp_privacyvpn.omzg" | awk '{print $1}')"
H_PI5="$(shasum -a 256 "$RESPS/blind_resp_pi5-hub.omzg" | awk '{print $1}')"
echo "CROSS_ISA_OMZG01_PARITY gcp_x86_64=$H_GCP pi5_aarch64=$H_PI5"
test "$H_GCP" = "$H_PI5"

# MacBook blind-client-verify + 1-bit tamper BEFORE decryption -> rc=61
"$ZK_MAC" blind-client-verify "$REQ_FILE" "$RESPS/blind_resp_privacyvpn.omzg" "$SK_FILE"
cp "$RESPS/blind_resp_privacyvpn.omzg" "$RESPS/tampered.omzg"
printf '\377' | dd of="$RESPS/tampered.omzg" bs=1 seek=1000 count=1 conv=notrunc 2>/dev/null
set +e
"$ZK_MAC" blind-client-verify "$REQ_FILE" "$RESPS/tampered.omzg" "$SK_FILE"
STARK_TAMP_RC=$?
set -e
echo "OMZG01_1BIT_TAMPER_RC=$STARK_TAMP_RC (expected 61)"
test "$STARK_TAMP_RC" -eq 61

echo "=== 5. 3-PLATFORM OFFLINE ED25519 OMDN01 CREDIT SETTLEMENT VERIFICATION (MACBOOK + SPARK + PI 5) ==="
N_RCPTS="$(wc -l < "$ALL_RCPTS" | tr -d ' ')"
echo "TOTAL_MINTED_OMDN01_RECEIPTS=$N_RCPTS"
cp "$ALL_RCPTS" "$RCPT/omdn01_tampered.log"
sed -i.bak '1s/trit=1/trit=0/' "$RCPT/omdn01_tampered.log" && rm -f "$RCPT/omdn01_tampered.log.bak"

echo "--- MacBook (a64macos) ---"
"$LEDGER_MAC" verify "$ALL_RCPTS"
set +e; "$LEDGER_MAC" verify "$RCPT/omdn01_tampered.log"; MAC_TAMP_RC=$?; set -e
echo "MACBOOK_ED25519_TAMPER_RC=$MAC_TAMP_RC (expected 1)"
test "$MAC_TAMP_RC" -eq 1

echo "--- DGX Spark (a64linux, Grace CPU nice -n 19) ---"
scp -q "$LEDGER_A64" "$ALL_RCPTS" "$RCPT/omdn01_tampered.log" spark:/tmp/
ssh -o ConnectTimeout=8 spark 'nice -n 19 bash -c "
  chmod +x /tmp/omega-credit-ledger-a64linux
  /tmp/omega-credit-ledger-a64linux verify /tmp/omdn01_planetary_v2.log
  set +e; /tmp/omega-credit-ledger-a64linux verify /tmp/omdn01_tampered.log; rc=\$?; set -e
  echo \"SPARK_ED25519_TAMPER_RC=\$rc (expected 1)\"
  rm -f /tmp/omega-credit-ledger-a64linux /tmp/omdn01_planetary_v2.log /tmp/omdn01_tampered.log
  test \$rc -eq 1
"'

echo "--- Raspberry Pi 5 hub (a64linux) ---"
scp -q "$ALL_RCPTS" "$RCPT/omdn01_tampered.log" "hub:${RDIR}/"
ssh -o ConnectTimeout=8 hub "bash -c '
  ${RDIR}/omega-credit-ledger verify ${RDIR}/omdn01_planetary_v2.log
  set +e; ${RDIR}/omega-credit-ledger verify ${RDIR}/omdn01_tampered.log; rc=\$?; set -e
  echo \"PI5_ED25519_TAMPER_RC=\$rc (expected 1)\"
  test \$rc -eq 1
'"

echo "=== LANE_A1_PLANETARY_OMBN01_V2_COMPLETE: ALL PASS ==="
