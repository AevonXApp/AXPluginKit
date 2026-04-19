#!/usr/bin/env bash
# uninstall.sh — runs before AevonX stops the service and removes the binary.
# Undo every change made in setup.sh, in reverse order.
# AevonX handles: stop service, remove binary, remove config dir, remove hooks.
# You handle: firewall rules, logrotate, runtime data dirs, generated secrets.

set -euo pipefail

PLUGIN_SLUG="your-plugin"
PLUGIN_DIR="/etc/aevonx/plugins/$PLUGIN_SLUG"
DATA_DIR="/var/lib/$PLUGIN_SLUG"
LOG_DIR="/var/log/$PLUGIN_SLUG"

# ── 6. Plugin-specific cleanup ─────────────────────────────────────────────────

# Undo anything added in step 6 of setup.sh

# ── 5. Remove logrotate config ─────────────────────────────────────────────────

rm -f /etc/logrotate.d/"$PLUGIN_SLUG"

# ── 4. Close firewall port ─────────────────────────────────────────────────────

PORT_FILE="$PLUGIN_DIR/.port"
if [ -f "$PORT_FILE" ]; then
    PORT=$(cat "$PORT_FILE")

    if command -v ufw &>/dev/null; then
        ufw delete allow in on lo to any port "$PORT" proto tcp 2>/dev/null || true
    elif command -v firewall-cmd &>/dev/null; then
        firewall-cmd --permanent --zone=internal --remove-port="$PORT/tcp" 2>/dev/null || true
        firewall-cmd --reload 2>/dev/null || true
    fi
fi

# ── 1. Remove runtime data ─────────────────────────────────────────────────────
# AevonX removes the config dir. Remove runtime data here.
# Omit DATA_DIR if you want to preserve user data across reinstalls.

rm -rf "$DATA_DIR" "$LOG_DIR"

echo "$PLUGIN_SLUG uninstalled cleanly."
