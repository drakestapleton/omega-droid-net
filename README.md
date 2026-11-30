# `omega-droid-net` — 29 KiB Sovereign Global Git Mirror & Encrypted Peer Mesh

![Omega Droid Network — 5-Continent K6 Encrypted Mesh](docs/omega-droid-net-release.png)

> **Zero-Ask Pledge:** Nothing for sale. No login, no email wall, no waitlist, no telemetry, no cookies, and zero trackers. Licensed under **Apache-2.0 WITH LLVM-exception**.

## What Does This Actually Do for You Today?

If GitHub, Cloudflare, or a commercial VPN provider locks you out or logs your traffic tomorrow, most self-hosted replacements still force you to run `2–4 GB` of Docker containers, Go runtimes, and databases just to idle.

`omega-droid-net` ships **3 tiny, standalone static Linux ELF binaries** compiled from **100% Pure Seeded Omega (OM-2)** (`zero C`, `zero libc`, `zero Go`, `zero Docker`, `zero Python`) that turn any spare **Raspberry Pi 5 (`aarch64`)** or **`$4` Linux VPS (`x86_64`)** into a cooperative edge node in **30 seconds**:

1. **Global Read-Only Git & Strand Mirror (`omega-forge-mirror`, `29 KiB` ARM64 / `165 KiB` x86_64):** Serves plain `git clone` mirrors and `OLLMSP01` AI strand packs on `:8080` with zero nginx or Apache (`GET`/`HEAD` only, refuses `..` traversal with `403`, refuses `0.0.0.0` wildcard bind).
2. **Zero-Account Encrypted Peer Mesh (`omega-droid-node`, `118 KiB` ARM64 / `731 KiB` x86_64):** Connects regional nodes into an authenticated `OMTN01` mesh (`:19431`, mutual RFC 8032 Ed25519 + ephemeral X25519 + `AEAD_CHACHA20_POLY1305` + `memfd` anti-replay ring) in `~636 KB` RAM — zero Tailscale, zero Headscale, zero third-party control planes.
3. **Offline Ed25519 Uptime & Integrity Ledger (`omega-credit-ledger`, `45 KiB` ARM64 / `275 KiB` x86_64):** Independently probes sites and peers from multiple continents, emits Ed25519-signed `OMDN01` receipts, and verifies them offline fail-closed (1-bit tamper refused with `exit 1`).

---

## Try It in 30 Seconds (Raspberry Pi 5 or `$4` Linux VPS)

```bash
git clone https://github.com/drakestapleton/omega-droid-net.git
cd omega-droid-net
sudo ./scripts/join.sh <your-region-code>   # e.g. nyc, lon, tok, home-pi5
```

`join.sh` detects `x86_64` vs `aarch64`, verifies `bin/SHA256SUMS.txt`, runs `omega-droid-node selftest`, generates a local Ed25519 identity (`/etc/omega-droid/droid.{key,pub}`), starts `omega-droid.service` (`:19431`) and `omega-forge-mirror.service` (`:8080`), and emits your first signed `OMDN01` receipt.

### Verify It Yourself Offline

```bash
cd bin && shasum -a 256 -c SHA256SUMS.txt
./omega-droid-node-a64linux selftest          # on ARM64 / Pi 5 (or -x86linux on x86_64)
./omega-credit-ledger-a64linux verify receipts.log
```

---

## Measured Live Reference Mesh (5 Continents, 2026-11-30)

- **6 global nodes (`or`, `ca`, `eu`, `br`, `jp`, `au`):** `30/30` directed `K_6` `OMTN01` encrypted handshakes PASS; rogue Ed25519 key refused fail-closed (`code=21`).
- **Simultaneous global stress test:** `60/60` concurrent inter-continental sessions PASS, `632–636 KB` live RSS per node, `0` service restarts.
- **Global Git mirror check:** `24/24` live `git ls-remote` across 6 continents (`4` flagship repos) + `6/6` `403 Forbidden` on `/../etc/passwd`.
- **Pi 5 ARM64 offline credit ledger check:** `6/6` real 5-continent Ed25519 receipts verified (`verified=6 rejected=0`); 1-bit signature flip refused (`exit=1`).

## What Is NOT Built Yet (Honest Scope)

- **Automatic public TLS/DNS provisioning for community joiners:** `omega-forge-mirror` serves plain HTTP on `:8080` today; putting TLS 1.3 (`omega-edge` `:443`) + public DNS in front of new community nodes is manual today.
- **Automated multi-tenant credit exchange & automatic repo push-gossip:** `omega-credit-ledger` verifies signed uptime receipts offline today; automated credit redemption and peer-to-peer Git push replication without operator scripts are not built yet.
- **Android / iOS native mobile VPN app:** Linux `x86_64`, Linux `aarch64`, and macOS Apple Silicon work today; a native mobile `VpnService` wrapper is not built yet.

## Rebuild From Pure `.om` Source

```bash
sh scripts/build.sh
```

## License & Trade Names

Licensed under **Apache-2.0 WITH LLVM-exception** (see [LICENSE](LICENSE) and [NOTICE](NOTICE)).
