# `omega-droid-net` — Global Pure-Omega Droid Network & Sovereign Forge CDN

![Omega Droid Network — 5-Continent K6 Encrypted Mesh](docs/omega-droid-net-release.png)

> **What this unlocks:** Turn any spare Raspberry Pi 5 (`aarch64`) or `$4` Linux VPS (`x86_64`) into a verified node of the **5-Continent Pure-Omega Droid Network** in 30 seconds — running an encrypted `OMTN01` peer mesh (`:19431`), a read-only Interplane Git Forge & Strand mirror (`:8080`), and an Ed25519-signed uptime credit receipt generator in **`< 2 MB` of RAM total**, with **zero Docker, zero Go, zero C, zero libc, zero Tailscale, and zero trackers**.

Think of conventional cloud infrastructure like requiring a semi-truck (`2–4 GB` RAM of containers and runtimes) to deliver a postcard. Every binary in `omega-droid-net` is a standalone static ELF compiled from **100% Pure Seeded Omega (OM-2)** (`166–731 KiB` on disk, `~636 KB` RSS at runtime), so a single `$4–$6/mo` box or home Pi 5 can host dozens of open-source Forges and participate in a global cryptographic mesh simultaneously.

---

## Included Pure-Omega Static Binaries (`x86linux` + `a64linux`)

| Binary | Role | Protocol & Security Invariants |
|---|---|---|
| `omega-droid-node` | Encrypted mesh peer (`:19431`) + Tier-0 global patrol | Mutual RFC 8032 Ed25519 + ephemeral RFC 7748 X25519 + RFC 8439 `AEAD_CHACHA20_POLY1305` + `memfd`/`flock` anti-replay + Ed25519-signed `OMDN01` receipts |
| `omega-forge-mirror` | Read-only Git dumb-HTTP & Strand mirror (`:8080`) | `GET`/`HEAD` only, refuses `..` traversal (`403`), refuses `0.0.0.0` wildcard bind, `O_NOFOLLOW`, closes 0-byte preconnects silently |
| `omega-credit-ledger` | Offline Ed25519 receipt verifier & credit tally | Verifies every `OMDN01` receipt signature fail-closed; rejects any 1-bit tamper (`exit 1`) |

---

## Join the Network in 30 Seconds (Raspberry Pi 5 or Linux VPS)

```bash
git clone https://interplane.io/git/omega-droid-net.git
cd omega-droid-net
sudo ./scripts/join.sh <your-region-code>   # e.g. nyc, lon, tok, home-pi5
```

`join.sh` automatically detects `x86_64` vs `aarch64`, verifies `bin/SHA256SUMS.txt`, runs `omega-droid-node selftest`, generates your Ed25519 droid identity, starts `omega-droid.service` (`:19431`) and `omega-forge-mirror.service` (`:8080`), and emits your first Ed25519-signed `OMDN01` receipt.

## Verify Receipts Offline (Credit Ledger)

```bash
./bin/omega-credit-ledger-x86linux verify receipts.log
# Expected:
#   CREDIT_OK pk=... credits=+1
#   LEDGER_SUMMARY verified=6 rejected=0
```

## Rebuild Everything From Pure `.om` Source

```bash
sh scripts/build.sh
```

## License & Trade Names

Licensed under **Apache-2.0 WITH LLVM-exception** (see [LICENSE](LICENSE) and [NOTICE](NOTICE)).
