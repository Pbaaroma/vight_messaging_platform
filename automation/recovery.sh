#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")/.."

echo "=================================="
echo "     VIGHT AUTOMATIC RECOVERY"
echo "=================================="

RECOVERED=0
NETWORK_RECOVERY=0

SDN_MODE=0

CONTAINERS=(
    vight-mongodb
    vight-api
    vight-router
    vight-client-test
    vight-nginx
)

if ovs-vsctl br-exists br-sdn 2>/dev/null; then
    SDN_MODE=1
    CONTAINERS+=(vight-ryu vight-client-b)
    echo "[MODE] SDN/NFV network detected"
else
    echo "[MODE] Original VIGHT network detected"
fi

for container in "${CONTAINERS[@]}"; do
    if [ "$(docker inspect -f '{{.State.Running}}' "$container" 2>/dev/null)" != "true" ]; then
        echo "[RECOVERY] Starting $container..."
        docker start "$container"
        RECOVERED=1

        if [ "$container" != "vight-nginx" ]; then
                NETWORK_RECOVERY=1
        fi

    else
        echo "[OK] $container is running"
    fi
done

if [ "$RECOVERED" -eq 1 ]; then
    echo ""
    echo "[RECOVERY] Waiting for services..."
    sleep 5

    if [ "$SDN_MODE" -eq 1 ]; then
    echo "[RECOVERY] Checking SDN interfaces..."
    sudo ./network/sdn/setup_sdn.sh

fi
    if [ "$NETWORK_RECOVERY" -eq 1 ]; then
    echo "[RECOVERY] Restoring network routing and firewall..."
    ./network/router/setup_routing.sh
fi

echo "[RECOVERY] Restoring NFV rate-limiting policy..."
    ./network/firewall/ratelimit_rules.sh on

elif [ "$NETWORK_RECOVERY" -eq 1 ]; then
    echo "[RECOVERY] Restoring original network..."
    ./network/router/setup_routing.sh
fi

echo ""
echo "[RECOVERY] Verifying system health..."
./automation/health_check.sh

if [ "$SDN_MODE" -eq 1 ]; then
    echo ""
    echo "[RECOVERY] Verifying SDN/NFV health..."

    sudo ovs-vsctl show

    curl -fsS http://127.0.0.1:8080/blocklist
    echo ""

    for client in vight-client-test vight-client-b; do
        docker exec "$client" ip link show ovs0
        docker exec "$client" nc -z -w 3 172.25.20.2 8000
        echo "[PASS] $client backend connectivity"
    done

    docker exec vight-router iptables -L VIGHT_RATELIMIT -n -v

    echo "[PASS] SDN/NFV health checks completed"
fi

echo ""
echo "VIGHT RECOVERY CHECK COMPLETED"
