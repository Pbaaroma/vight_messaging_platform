#!/bin/bash
# =====================================================================
# ratelimit_rules.sh - NFV: per-source connection rate limit
# =====================================================================
#
#   - Each client IP may open at most RATE new TCP connections per second
#     to the API (with a burst allowance of BURST). Extra attempts are
#     dropped and counted.
#   - Connections that are already open (e.g. a WebSocket chat session)
#     are never affected: they match the "ESTABLISHED" accept rule that
#     comes first in the team's chain.
#
# Usage (run from the repo root, on the Docker host):
#   ./network/firewall/ratelimit_rules.sh          # turn the limit ON
#   ./network/firewall/ratelimit_rules.sh off      # turn it OFF (baseline)
#   RATE=3 BURST=6 ./network/firewall/ratelimit_rules.sh   # custom limits
#
# Order matters: run firewall_rules.sh FIRST 
set -euo pipefail

MODE="${1:-on}"
RATE="${RATE:-5}"                 # sustained new connections / second / source IP
BURST="${BURST:-10}"              # extra connections tolerated in a quick burst
API_IP="${API_IP:-172.25.20.2}"   # same API address the team's firewall allows
API_PORT="${API_PORT:-8000}"
ROUTER="vight-router"

if [ "$(docker inspect -f '{{.State.Running}}' "$ROUTER" 2>/dev/null)" != "true" ]; then
    echo "ERROR: $ROUTER is not running."; exit 1
fi

# Everything between <<'EOF' and EOF runs INSIDE the router container
# (docker exec -i ... sh -s reads the script from stdin). The values after
# "--" arrive in the container as $1..$5.
docker exec -i "$ROUTER" sh -s -- "$MODE" "$RATE" "$BURST" "$API_IP" "$API_PORT" <<'EOF'
set -eu
MODE="$1"; RATE="$2"; BURST="$3"; API_IP="$4"; API_PORT="$5"

if [ "$MODE" = "off" ]; then
    # Unhook our chain from the team's chain, then empty and delete it.
    iptables -D VIGHT_FORWARD -j VIGHT_RATELIMIT 2>/dev/null || true
    iptables -F VIGHT_RATELIMIT 2>/dev/null || true
    iptables -X VIGHT_RATELIMIT 2>/dev/null || true
    echo "VIGHT rate limit: OFF"
    exit 0
fi

# The team's chain must exist (created by firewall_rules.sh).
iptables -L VIGHT_FORWARD -n >/dev/null 2>&1 || {
    echo "VIGHT_FORWARD chain missing - run network/firewall/firewall_rules.sh first"; exit 1; }

# Our own chain, rebuilt from scratch every time so re-running never
# creates duplicate rules.
iptables -N VIGHT_RATELIMIT 2>/dev/null || true
iptables -F VIGHT_RATELIMIT

# THE RATE LIMIT RULE. It matches a packet only if:
#   - it is going to the API port           (-d / -p / --dport)
#   - it starts a NEW connection            (conntrack state NEW)
#   - AND its source IP is ABOVE the rate   (hashlimit keeps one counter
#     per source IP: --hashlimit-mode srcip)
# Matching packets are dropped. A normal client opens one connection and
# never reaches the limit; a flood does.
iptables -A VIGHT_RATELIMIT \
  -d "$API_IP" -p tcp --dport "$API_PORT" \
  -m conntrack --ctstate NEW \
  -m hashlimit --hashlimit-name vight_new --hashlimit-mode srcip \
  --hashlimit-above "${RATE}/second" --hashlimit-burst "$BURST" \
  -j DROP

# Hook our chain into the team's chain at position 2: right AFTER their
# "allow ESTABLISHED,RELATED" rule (so open chats are untouched) and
# BEFORE their "allow client -> API" rule (so the limit applies first).
iptables -C VIGHT_FORWARD -j VIGHT_RATELIMIT 2>/dev/null || \
  iptables -I VIGHT_FORWARD 2 -j VIGHT_RATELIMIT

echo "VIGHT rate limit: ON (${RATE}/s, burst ${BURST}, per source IP, ${API_IP}:${API_PORT})"
EOF
