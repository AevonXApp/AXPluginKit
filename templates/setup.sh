#!/usr/bin/env bash
# setup.sh — runs once after AevonX places your binary and creates the systemd service.
# Mirror every change here in uninstall.sh.
# Exit non-zero to abort installation and trigger a rollback.

set -euo pipefail

PLUGIN_SLUG="your-plugin"
PLUGIN_DIR="/etc/aevonx/plugins/$PLUGIN_SLUG"
DATA_DIR="/var/lib/$PLUGIN_SLUG"
LOG_DIR="/var/log/$PLUGIN_SLUG"
BINARY="/usr/local/bin/$PLUGIN_SLUG"

# ── 1. Create runtime directories ─────────────────────────────────────────────
# AevonX creates the plugin config dir; create any extra dirs your binary needs.

mkdir -p "$DATA_DIR" "$LOG_DIR"
chown -R nobody:nogroup "$DATA_DIR" "$LOG_DIR" 2>/dev/null || true

# ── 2. Check dependencies ──────────────────────────────────────────────────────
# Install system packages your plugin requires.

# Example: ensure git is installed
# if ! command -v git &>/dev/null; then
#     apt-get install -y git 2>/dev/null || yum install -y git 2>/dev/null || true
# fi

# ── 3. Generate secrets (only on first install) ────────────────────────────────

TOKEN_FILE="$PLUGIN_DIR/.api_token"
if [ ! -f "$TOKEN_FILE" ]; then
    TOKEN=$(openssl rand -hex 32)
    echo "$TOKEN" > "$TOKEN_FILE"
    chmod 600 "$TOKEN_FILE"

    # Optionally inject the token into config.avx
    # python3 - "$PLUGIN_DIR/config.avx" "$TOKEN" <<'PYEOF'
    # import json, sys
    # path, token = sys.argv[1], sys.argv[2]
    # with open(path) as f: cfg = json.load(f)
    # for section in cfg.get("config_schema", []):
    #     for field in section.get("fields", []):
    #         if field["key"] == "api_key":
    #             field["value"] = token
    # with open(path, "w") as f: json.dump(cfg, f, indent=2)
    # PYEOF
fi

# ── 4. Find a free port and open it in the firewall ───────────────────────────

PORT_FILE="$PLUGIN_DIR/.port"
if [ ! -f "$PORT_FILE" ]; then
    PORT=9460
    while ss -ltn 2>/dev/null | grep -q ":$PORT "; do
        PORT=$((PORT + 1))
    done
    echo "$PORT" > "$PORT_FILE"
fi

PORT=$(cat "$PORT_FILE")

if command -v ufw &>/dev/null; then
    ufw allow in on lo to any port "$PORT" proto tcp comment "$PLUGIN_SLUG" 2>/dev/null || true
elif command -v firewall-cmd &>/dev/null; then
    firewall-cmd --permanent --zone=internal --add-port="$PORT/tcp" 2>/dev/null || true
    firewall-cmd --reload 2>/dev/null || true
fi

# ── 5. Configure log rotation ──────────────────────────────────────────────────

cat > /etc/logrotate.d/"$PLUGIN_SLUG" <<EOF
$LOG_DIR/*.log {
    daily
    rotate 14
    compress
    missingok
    notifempty
    create 0640 nobody nogroup
}
EOF

# ── 6. Plugin-specific setup ───────────────────────────────────────────────────
# Add anything else your plugin needs here.

echo "$PLUGIN_SLUG setup complete."
