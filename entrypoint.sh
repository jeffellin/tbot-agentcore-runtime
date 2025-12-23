#!/bin/bash
# entrypoint.sh - Container entrypoint that sets up tbot credentials and starts the agent
set -euo pipefail

echo "=== Teleport Bot AgentCore Runtime Startup ==="

# Get Teleport configuration from environment
TELEPORT_PROXY="${TELEPORT_PROXY:-}"
TELEPORT_APP="${TELEPORT_APP:-}"
TELEPORT_BOT_NAME="${TELEPORT_BOT_NAME:-tbot-agent}"

# Validate environment variables
if [ -z "$TELEPORT_PROXY" ]; then
    echo "ERROR: TELEPORT_PROXY environment variable not set"
    exit 1
fi

if [ -z "$TELEPORT_APP" ]; then
    echo "ERROR: TELEPORT_APP environment variable not set"
    exit 1
fi

echo "Configuration:"
echo "  TELEPORT_PROXY: $TELEPORT_PROXY"
echo "  TELEPORT_APP: $TELEPORT_APP"
echo "  TELEPORT_BOT_NAME: $TELEPORT_BOT_NAME"
echo

# Run tbot setup to generate credentials
echo "Generating Teleport credentials..."
if ! /app/tbot_setup.sh "$TELEPORT_PROXY" "$TELEPORT_APP" "$TELEPORT_BOT_NAME"; then
    echo "ERROR: Failed to generate Teleport credentials"
    exit 1
fi

echo "Credentials generated successfully"
echo

# Start the agent with OpenTelemetry instrumentation
echo "Starting AgentCore runtime..."
exec opentelemetry-instrument python -m tbot_agent_core