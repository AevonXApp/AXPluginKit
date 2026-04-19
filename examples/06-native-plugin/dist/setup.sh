#!/usr/bin/env bash
# setup.sh — ServerPulse post-install setup
# Runs once after AevonX places the binary and creates the systemd service.
# Exit non-zero to abort installation.

set -euo pipefail

PLUGIN_DIR="/etc/aevonx/plugins/server-pulse"
DATA_DIR="/var/lib/server-pulse"
LOG_DIR="/var/log/server-pulse"
BINARY="/usr/local/bin/server-pulse"

# ── Directories ───────────────────────────────────────────────────────────────

mkdir -p "$DATA_DIR" "$LOG_DIR"
chown -R nobody:nogroup "$DATA_DIR" "$LOG_DIR" 2>/dev/null || true

# ── Generate API token if not already set ─────────────────────────────────────

TOKEN_FILE="$PLUGIN_DIR/.stats_token"
if [ ! -f "$TOKEN_FILE" ]; then
    TOKEN=$(openssl rand -hex 32)
    echo "$TOKEN" > "$TOKEN_FILE"
    chmod 600 "$TOKEN_FILE"

    # Inject the generated token into config.avx
    if command -v python3 &>/dev/null; then
        python3 - "$PLUGIN_DIR/config.avx" "$TOKEN" <<'PYEOF'
import json, sys
path, token = sys.argv[1], sys.argv[2]
with open(path) as f: cfg = json.load(f)
for section in cfg.get("config_schema", []):
    for field in section.get("fields", []):
        if field["key"] == "stats_token":
            field["value"] = token
with open(path, "w") as f: json.dump(cfg, f, indent=2)
PYEOF
    fi
fi

# ── Find a free port for the stats API ───────────────────────────────────────

PORT_FILE="$PLUGIN_DIR/.stats_port"
if [ ! -f "$PORT_FILE" ]; then
    PORT=9450
    while ss -ltn 2>/dev/null | grep -q ":$PORT "; do
        PORT=$((PORT + 1))
    done
    echo "$PORT" > "$PORT_FILE"
fi

# ── Open firewall port (internal only — blocked externally by AevonX) ─────────

PORT=$(cat "$PORT_FILE")

if command -v ufw &>/dev/null; then
    ufw allow in on lo to any port "$PORT" proto tcp comment "server-pulse stats" 2>/dev/null || true
elif command -v firewall-cmd &>/dev/null; then
    firewall-cmd --permanent --zone=internal --add-port="$PORT/tcp" 2>/dev/null || true
    firewall-cmd --reload 2>/dev/null || true
fi

# ── Logrotate ─────────────────────────────────────────────────────────────────

cat > /etc/logrotate.d/server-pulse <<EOF
$LOG_DIR/*.log {
    daily
    rotate 14
    compress
    missingok
    notifempty
    create 0640 nobody nogroup
}
EOF

# ── Run initial collection ────────────────────────────────────────────────────

"$BINARY" collect --once 2>/dev/null || true

echo "ServerPulse setup complete. Stats API on port $PORT."
