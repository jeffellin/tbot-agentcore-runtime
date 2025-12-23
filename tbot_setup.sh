#!/bin/bash
# tbot_setup.sh - Setup tbot and generate Teleport application credentials
#
# Usage: ./tbot_setup.sh <proxy_addr> <app_name> <bot_name>
#
# Arguments:
#   proxy_addr: Teleport proxy address (e.g., 'proxy.example.com:443')
#   app_name: Application name in Teleport
#   bot_name: Bot name configured in Teleport
#
# Returns:
#   Exit 0 on success with credentials in /tmp/tbot-certs/
#   Exit 1 on failure with error message to stderr

set -euo pipefail

# Parse arguments
if [ $# -lt 3 ]; then
    echo "Error: Missing required arguments" >&2
    echo "Usage: $0 <proxy_addr> <app_name> <bot_name>" >&2
    exit 1
fi

PROXY_ADDR="$1"
APP_NAME="$2"
BOT_NAME="$3"

# Paths
TBOT_PATH="/tmp/tbot"
DATA_DIR="/tmp/tbot-data"
CERTS_DIR="/tmp/tbot-certs"
CONFIG_FILE="/tmp/tbot-config.yaml"

# Find tbot binary - check multiple locations
TBOT_SOURCE=""
for loc in "/var/task/tbot" "/app/tbot" "./tbot"; do
    if [ -f "$loc" ]; then
        TBOT_SOURCE="$loc"
        break
    fi
done

if [ -z "$TBOT_SOURCE" ]; then
    echo "Error: tbot binary not found. Checked /var/task/tbot, /app/tbot, ./tbot" >&2
    exit 1
fi

# Copy tbot to /tmp and make it executable (since source may be read-only)
echo "Preparing tbot binary from $TBOT_SOURCE..." >&2
if [ ! -f "$TBOT_PATH" ]; then
    cp "$TBOT_SOURCE" "$TBOT_PATH"
fi
chmod 755 "$TBOT_PATH"

# Clean and create directories
echo "Setting up directories..." >&2
for dir in "$DATA_DIR" "$CERTS_DIR"; do
    if [ -d "$dir" ]; then
        rm -rf "$dir"
    fi
    mkdir -p "$dir"
done

# Create tbot config file for IAM join method
echo "Creating tbot configuration..." >&2
cat > "$CONFIG_FILE" <<EOF
version: v2
oneshot: true
proxy_server: ${PROXY_ADDR}
onboarding:
  join_method: iam
  token: ${BOT_NAME}
storage:
  type: directory
  path: ${DATA_DIR}
services:
  - type: application
    app_name: ${APP_NAME}
    destination:
      type: directory
      path: ${CERTS_DIR}
EOF

# Run tbot to generate credentials
echo "Running tbot to generate credentials..." >&2
if ! "$TBOT_PATH" start -c "$CONFIG_FILE" 2>&1; then
    echo "Error: tbot execution failed" >&2
    exit 1
fi

# Verify credentials exist
CERT_FILE="${CERTS_DIR}/tlscert"
KEY_FILE="${CERTS_DIR}/key"

if [ ! -f "$CERT_FILE" ] || [ ! -f "$KEY_FILE" ]; then
    echo "Error: Credentials not generated" >&2
    exit 1
fi

echo "Credentials generated successfully" >&2
echo "${CERTS_DIR}"
exit 0