#!/bin/bash
# =====================================================================
# VIGHT RATE-LIMIT TEST (same style as allow_test.sh / deny_test.sh)
# =====================================================================
# Fires a burst of simultaneous new connections from one client and counts
# how many the router lets through, then checks the OTHER client is
# unaffected (the limit is per source IP).
#
# Needs: team lab up, setup_sdn.sh done (for vight-client-b), and
#        ./network/firewall/ratelimit_rules.sh already turned ON.
# Run:   ./security/tests/ratelimit_test.sh [attempts]
set -euo pipefail

API_IP="172.25.20.2"
API_PORT="8000"
ATTEMPTS="${1:-40}"
FLOODER="vight-client-b"
QUIET="vight-client-test"

# Open $2 connections at the same time from container $1; print how many
# succeeded. nc -z only tests that the TCP handshake completes. -w 1 gives
# up after 1 second.
burst() {
    docker exec "$1" sh -c "
        for i in \$(seq 1 $2); do
            ( nc -z -w 1 $API_IP $API_PORT && echo ok ) &
        done | grep -c ok || true"
}

echo "=================================="
echo "     VIGHT RATE-LIMIT TEST"
echo "=================================="

echo ""
echo "[STEP 1] $FLOODER opens $ATTEMPTS connections at once"
ALLOWED=$(burst "$FLOODER" "$ATTEMPTS")
echo "         allowed: $ALLOWED / $ATTEMPTS"
if [ "$ALLOWED" -lt "$ATTEMPTS" ]; then
    echo "[PASS] Excess connections were dropped"
else
    echo "[FAIL] Nothing was rate limited (is ratelimit_rules.sh ON?)"; exit 1
fi

echo ""
echo "[STEP 2] A different client is not affected"
if docker exec "$QUIET" nc -z -w 3 "$API_IP" "$API_PORT"; then
    echo "[PASS] $QUIET can still connect"
else
    echo "[FAIL] $QUIET was affected by another client's flood"; exit 1
fi

echo ""
echo "[EVIDENCE] Router rate-limit rule counters (pkts dropped):"
docker exec vight-router iptables -L VIGHT_RATELIMIT -v -n -x

echo ""
echo "VIGHT RATE-LIMIT TEST: PASSED"
