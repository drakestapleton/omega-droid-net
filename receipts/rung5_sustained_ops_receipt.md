# Rung 5 Verification Receipt — Sustained Operations Hardening (`omega-droid-net` WS3 + WS5)

- **Date (UTC):** `2026-12-10`
- **Repository:** `omega-droid-net` (`100%` Pure Seeded `OM-2` + Lean `4.36.0`; zero C/gcc, zero Python in core engines)
- **Pure-OM-2 Hardened Engines (`omega-inspector scan --strict CLEAN`):**
  - `src/bounty_market_ombn01.om` (v3 `OMER01`, `rc=0 CLEAN`, `functions=58`, `max_regs=15`, `reg_over=0`, `spill_regs=0`): replaces fixed `64 KiB` flat replay log (`rc=50`) with fixed-size **`32,896 B`** epoch-rotating Merkle/Bloom replay ledger (`128 B` authenticated header + `16,384 B` `active_bloom` + `16,384 B` `prev_bloom`, `k=4` SHA-256 probes, `EPOCH_SLOT_CAP=2048`, chained SHA-256 Merkle roots, cross-epoch replay block `rc=49`, 1-bit tamper `rc=61`), preserving all v2 zero-trust sandbox invariants (`RLIMIT_FSIZE=0`, pinned verifier/input SHA-256 `rc=62`, verifier fail `rc=63`, zero caller score trust, RFC 8032 Ed25519).
  - `src/droid_funnel_v3.om` (`OMFN03`, `rc=0 CLEAN`, `functions=51`, `max_regs=17`, `reg_over=0`): 3-stage verification funnel — Stage 1 Edge filter (`< 50 µs` budget: O(1) quarantine fast-drop `rc=54`, magic/header check, payload ceiling, epoch window stale `rc=51`/future `rc=52`, token-bucket `burst=64` `rc=48`, keyed pre-check), Stage 2 `prlimit64` sandbox (`maps_rwx=0`, `RLIMIT_FSIZE=0`, `RLIMIT_CORE=0`, `RLIMIT_CPU=5`) + Ed25519 + `OMER01`, Stage 3 deterministic slashing (`rep=100`, `-25`/strike) & `176 B` Ed25519-signed `OMQT01` cross-exit quarantine (`verify-quarantine` clean `rc=0`, 1-bit tamper `rc=61`).
- **Cryptographic Parameter Floors (2026-11-28 Audit Compliant):**
  - **ZK-STARK (`OMZG01`):** `scheme=ZK_STARK_FRI`, Goldilocks `p=2^64-2^32+1`, `field_bits=64`, `extension_degree=2`, `challenge_bits=128`, `trace_n=256`, `lde_n=8192`, `blowup_factor=16`, `fri_rounds=9`, `fri_queries=44`, `pow_grinding_bits=16`, `conjectured_soundness_bits=128`, `proven_johnson_bits=104`, `claims_crypto_security=true`.
- **Lean 4 Formal Verification (`proofs/Ombn01Settlement.lean`):** Verified on **Lean `4.36.0`** (`-DwarningAsError=true`), `sorry_count: 0`, `native_decide_count: 0`, `#print axioms: [propext, Classical.choice, Quot.sound]`, `broken_model_controls`: `neg_ctrl_cross_epoch_replay`, `neg_ctrl_stale_epoch_accept`, `neg_ctrl_quarantined_peer_mint`, `neg_ctrl_unbounded_ledger_growth`, plus all `10` v2 negative controls (`14/14` broken-model negative controls refuted; `24/24` total theorems including `epoch_rollover_preserves_non_replay`, `epoch_ledger_bounded_footprint`, `stale_epoch_rejected`, `slashing_monotone_and_quarantine`).
- **Binary Checksums (`bin/SHA256SUMS.txt`):** `12/12 OK` (original `8` persistent mesh binaries untouched; `omega-bounty-ombn01-{a64linux,x86linux}` v3 & `omega-droid-funnel-{a64linux,x86linux}` built via Spark `omc`).
- **Hardware Scope:** `CPU_ONLY` across DGX Spark (`aarch64`), Raspberry Pi 5 `hub` (`aarch64`), and all `7` live GCP `x86_64` regions (`privacyvpn`, `headscale-exit-or`, `omega-exit-{ca,eu,jp,au,br}`). Continuous 72-hour soak daemon on Spark (`PID 1795721`): **`OPEN`** (in-flight; accelerated chaos gate `gate_rung5_sustained_ops.sh` **PASS**).

## Live 9-Node Planetary `10,000`-Packet Flood & Cross-Exit Quarantine (`Chaos 1 & Chaos 2`)

| Node (`ISA`) | `10,000`-Pkt Flood (`valid / edge_drop / replay`) | Epoch Rollovers | `ledger_bytes` | `edge_p50_ns` | `edge_p99_ns` (`< 50,000`) | `forged_credit` | `OMQT01` Verify + 1-Bit Tamper |
|---|---|---:|---:|---:|---:|---:|---|
| `spark` (`aarch64`) | `4064 / 5872 / 64` | `7` | `32,896 B` | `128 ns` | **`224 ns`** | **`0`** | Issuer (`pk=cfd627aa...bff6`) + `rc=0` |
| `pi5-hub` (`aarch64`) | `4064 / 5872 / 64` | `7` | `32,896 B` | `277 ns` | **`592 ns`** | **`0`** | `OMQT01_VERIFY_OK`, tamper `rc=61` |
| `privacyvpn` (`x86_64`) | `4064 / 5872 / 64` | `7` | `32,896 B` | `1,131 ns` | **`3,377 ns`** | **`0`** | `OMQT01_VERIFY_OK`, tamper `rc=61` |
| `headscale-exit-or` (`x86_64`) | `4064 / 5872 / 64` | `7` | `32,896 B` | `1,197 ns` | **`3,537 ns`** | **`0`** | `OMQT01_VERIFY_OK`, tamper `rc=61` |
| `omega-exit-ca` (`x86_64`) | `4064 / 5872 / 64` | `7` | `32,896 B` | `1,147 ns` | **`3,013 ns`** | **`0`** | `OMQT01_VERIFY_OK`, tamper `rc=61` |
| `omega-exit-eu` (`x86_64`) | `4064 / 5872 / 64` | `7` | `32,896 B` | `1,203 ns` | **`3,594 ns`** | **`0`** | `OMQT01_VERIFY_OK`, tamper `rc=61` |
| `omega-exit-jp` (`x86_64`) | `4064 / 5872 / 64` | `7` | `32,896 B` | `1,246 ns` | **`4,215 ns`** | **`0`** | `OMQT01_VERIFY_OK`, tamper `rc=61` (rejoined after Chaos 1 kill) |
| `omega-exit-au` (`x86_64`) | `4064 / 5872 / 64` | `7` | `32,896 B` | `1,161 ns` | **`3,500 ns`** | **`0`** | `OMQT01_VERIFY_OK`, tamper `rc=61` |
| `omega-exit-br` (`x86_64`) | `4064 / 5872 / 64` | `7` | `32,896 B` | `1,207 ns` | **`3,618 ns`** | **`0`** | `OMQT01_VERIFY_OK`, tamper `rc=61` (rejoined after Chaos 1 kill) |

- **Chaos 1 Quorum Failover:** Live `systemctl stop omega-droid omega-forge-mirror` on `omega-exit-jp` and `omega-exit-br` -> `4/6` surviving persistent exits returned `HTTP 200`, Safe-Mode governor emitted `0` false alerts (`mode=NOMINAL`), 3-exit negative control tripped `rc=80`, and `jp`/`br` rejoined cleanly to `6/6` `active,active,active,active` + `HTTP 200`.
- **Stage 2 Sandbox Proof (`gate_rung2_bounty.sh` on Spark):** `OMFN03_SANDBOX_PASS maps_rwx=0 rlimit_fsize=0 rlimit_core=0 rlimit_cpu=5 score=10827`.
