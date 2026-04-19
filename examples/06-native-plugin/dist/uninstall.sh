#!/usr/bin/env bash
# uninstall.sh — ServerPulse cleanup
# Runs before AevonX stops the service and removes the binary.
# Mirror of every change made in setup.sh.

set -euo pipefail

PLUGIN_DIR="/etc/aevonx/plugins/server-pulse"
DATA_DIR="/var/lib/server-pulse"
LOG_DIR="/var/log/server-pulse"

# ── Close firewall port ───────────────────────────────────────────────────────

PORT_FILE="$PLUGIN_DIR/.stats_port"
if [ -f "$PORT_FILE" ]; then
    PORT=$(cat "$PORT_FILE")

    if command -v ufw &>/dev/null; then
        ufw delete allow in on lo to any port "$PORT" proto tcp 2>/dev/null || true
    elif command -v firewall-cmd &>/dev/null; then
        firewall-cmd --permanent --zone=internal --remove-port="$PORT/tcp" 2>/dev/null || true
        firewall-cmd --reload 2>/dev/null || true
    fi
fi

# ── Remove logrotate config ───────────────────────────────────────────────────

rm -f /etc/logrotate.d/server-pulse

# ── Remove data and logs ──────────────────────────────────────────────────────
# AevonX removes the config dir — we clean up runtime data here.

rm -rf "$DATA_DIR" "$LOG_DIR"

echo "ServerPulse uninstalled cleanly."
