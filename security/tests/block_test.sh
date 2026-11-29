#!/bin/bash
# =====================================================================
# VIGHT SDN IP-BLOCK TEST (same style as allow_test.sh / deny_test.sh)
# =====================================================================
# Needs: setup_sdn.sh done, Ryu (vight_blocker.py) running, API up.
# Run:   ./security/tests/block_test.sh
set -euo pipefail
 
API_IP="172.25.20.2"
API_PORT="8000"
REST="http://127.0.0.1:8080"
OK_CLIENT="vight-client-test"      # 172.25.10.2 - stays allowed
BLOCKED_CLIENT="vight-client-b"    # 172.25.10.4 - gets blocked
BLOCKED_IP="172.25.10.4"
 
# Succeeds (exit 0) if the container can open a TCP connection to the API.
reaches_api() {
    docker exec "$1" nc -z -w 3 "$API_IP" "$API_PORT" >/dev/null 2>&1
}
 
check() {   # check "<description>" <expected: pass|fail> <container>
    local desc="$1" expect="$2" container="$3" got
    if reaches_api "$container"; then got="pass"; else got="fail"; fi
    if [ "$got" = "$expect" ]; then
        echo "[PASS] $desc"
    else
        echo "[FAIL] $desc (expected connection to $expect, got $got)"
        exit 1
    fi
}
 
echo "=================================="
echo "     VIGHT SDN IP BLOCK TEST"
echo "=================================="
 
echo ""
echo "[STEP 1] Baseline: both clients can reach the API"
check "$OK_CLIENT can reach API"      pass "$OK_CLIENT"
check "$BLOCKED_CLIENT can reach API" pass "$BLOCKED_CLIENT"
 
echo ""
echo "[STEP 2] Block $BLOCKED_IP through the controller"
curl -fsS -X PUT "$REST/block/$BLOCKED_IP" >/dev/null
sleep 1
check "$BLOCKED_CLIENT is blocked"          fail "$BLOCKED_CLIENT"
check "$OK_CLIENT is still allowed"         pass "$OK_CLIENT"
 
echo ""
echo "[EVIDENCE] Flow table (drop rule + packet counters):"
sudo ovs-ofctl -O OpenFlow13 dump-flows br-sdn | grep "nw_src=$BLOCKED_IP" || true
 
echo ""
echo "[STEP 3] Unblock $BLOCKED_IP"
curl -fsS -X DELETE "$REST/block/$BLOCKED_IP" >/dev/null
sleep 1
check "$BLOCKED_CLIENT is restored" pass "$BLOCKED_CLIENT"
 
echo ""
echo "VIGHT SDN IP BLOCK TEST: PASSED"
 