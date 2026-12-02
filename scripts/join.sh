#!/usr/bin/env bash
# 1-Command Community Node Join Installer for the Pure-Omega Droid Network
# Supports Ubuntu/Debian on x86_64 ($4 VPS) and aarch64 (Raspberry Pi 5 / ARM64).
# Zero Docker, zero Go, zero C, zero Python, zero Tailscale.
#
# Usage:
#   sudo ./scripts/join.sh <region_code>   (e.g. sudo ./scripts/join.sh nyc)
set -euo pipefail

REG="${1:-community}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

if [ "$(id -u)" -ne 0 ]; then
  echo "ERROR: Run as root (sudo ./scripts/join.sh <region_code>)." >&2
  exit 1
fi

UNAME_M="$(uname -m)"
case "$UNAME_M" in
  x86_64|amd64) ARCH="x86linux" ;;
  aarch64|arm64) ARCH="a64linux" ;;
  *) echo "ERROR: Unsupported architecture: $UNAME_M" >&2; exit 1 ;;
esac

echo "=== [1/4] Verifying SHA256SUMS.txt for ${ARCH} ==="
(
  cd "$ROOT/bin"
  grep -- "-${ARCH}$" SHA256SUMS.txt | sha256sum -c -
)

echo "=== [2/4] Installing Pure-Omega static ELFs (zero libc) ==="
install -m 0755 "$ROOT/bin/omega-droid-node-${ARCH}" /usr/local/bin/omega-droid-node
install -m 0755 "$ROOT/bin/omega-forge-mirror-${ARCH}" /usr/local/bin/omega-forge-mirror
install -m 0755 "$ROOT/bin/omega-credit-ledger-${ARCH}" /usr/local/bin/omega-credit-ledger
install -m 0755 "$ROOT/bin/omega-wormhole-relay-${ARCH}" /usr/local/bin/omega-wormhole-relay

/usr/local/bin/omega-droid-node selftest
OMGW_SELFTEST=1 /usr/local/bin/omega-wormhole-relay

echo "=== [3/4] Generating Ed25519 Droid Identity & Services ==="
mkdir -p /etc/omega-droid /var/www/interplane-mirror/git
chmod 0700 /etc/omega-droid
if [ ! -f /etc/omega-droid/droid.key ]; then
  /usr/local/bin/omega-droid-node keygen /etc/omega-droid/droid
fi
if [ ! -f /etc/omega-droid/mesh_peers.pub ]; then
  cp /etc/omega-droid/droid.pub /etc/omega-droid/mesh_peers.pub
fi

PRIV_IP="$(hostname -I | awk '{print $1}')"

cat >/var/www/interplane-mirror/index.html <<HTML
<!doctype html>
<html lang="en"><head><meta charset="utf-8"><title>Interplane Community Mirror (${REG})</title>
<style>body{font-family:ui-monospace,monospace;max-width:720px;margin:48px auto;padding:0 16px;background:#0d1117;color:#e6edf3}</style>
</head><body>
<h1>Interplane Sovereign Community Mirror &mdash; ${REG}</h1>
<p>100% Pure Seeded OM-2 static ELF (zero libc, zero Docker, zero trackers).</p>
<p>Health: <code>/healthz</code> &middot; License: Apache-2.0 WITH LLVM-exception</p>
</body></html>
HTML

cat >/etc/systemd/system/omega-droid.service <<EOF
[Unit]
Description=Pure-Omega OMDN01 Droid Mesh Node (${REG})
After=network-online.target
Wants=network-online.target
[Service]
Type=simple
ExecStart=/usr/local/bin/omega-droid-node serve ${PRIV_IP}:19431 --key /etc/omega-droid/droid.key --allow-peer /etc/omega-droid/mesh_peers.pub
Restart=always
RestartSec=2
LimitNOFILE=65536
[Install]
WantedBy=multi-user.target
EOF

cat >/etc/systemd/system/omega-forge-mirror.service <<EOF
[Unit]
Description=Pure-Omega Interplane Forge Mirror (${REG})
After=network-online.target
Wants=network-online.target
[Service]
Type=simple
ExecStart=/usr/local/bin/omega-forge-mirror ${PRIV_IP}:8080 /var/www/interplane-mirror ${REG}
Restart=always
RestartSec=2
LimitNOFILE=65536
[Install]
WantedBy=multi-user.target
EOF

cat >/etc/systemd/system/omega-wormhole.service <<EOF
[Unit]
Description=Pure-Omega OMGW01+OMBS01 Wormhole Gene Relay (${REG})
After=network-online.target
Wants=network-online.target
[Service]
Type=simple
Environment=RELAY_BIND_IP=${PRIV_IP}
Environment=RELAY_PORT=19140
Environment=UPSTREAM_IP=127.0.0.1
Environment=UPSTREAM_PORT=19135
ExecStart=/usr/local/bin/omega-wormhole-relay
Restart=always
RestartSec=2
LimitNOFILE=65536
[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now omega-droid.service omega-forge-mirror.service omega-wormhole.service

echo "=== [4/4] Emitting Ed25519-Signed OMDN01 Join Receipt ==="
/usr/local/bin/omega-droid-node patrol "${REG}" --key /etc/omega-droid/droid.key
echo ""
echo "DONE! Your Pure-Omega Droid Node (${REG}) is live on :19431 (OMTN01), :8080 (Forge Mirror), and :19140 (OMGW01 Wormhole Relay)."
echo "Public Ed25519 Key: $(cat /etc/omega-droid/droid.pub)"
