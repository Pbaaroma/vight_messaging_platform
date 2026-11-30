#!/bin/bash
# =====================================================================
# teardown_sdn.sh - undo setup_sdn.sh and restore the team's original
#                   Docker client network.
# =====================================================================
set -euo pipefail
 
BRIDGE="br-sdn"
IFACE="ovs0"
DOCKER_CLIENT_NET="vight-client-net"
 
if [ "$(id -u)" -ne 0 ]; then
    echo "Run with sudo:  sudo $0"; exit 1
fi
 
# Unplug containers from OVS (ignore errors if a port is already gone).
for c in vight-router vight-client-test vight-client-b; do
    ovs-docker del-port "$BRIDGE" "$IFACE" "$c" 2>/dev/null || true
done
 
# Remove the second test client and the OVS bridge.
docker rm -f vight-client-b >/dev/null 2>&1 || true
ovs-vsctl --if-exists del-br "$BRIDGE"
 
# Put the router and client back on the Docker client network with their
# original addresses (skip if already connected).
reconnect() {
    docker inspect -f '{{json .NetworkSettings.Networks}}' "$1" | grep -q "\"$DOCKER_CLIENT_NET\"" \
        || docker network connect --ip "$2" "$DOCKER_CLIENT_NET" "$1"
}
reconnect vight-router      172.25.10.2
reconnect vight-client-test 172.25.10.3
 
echo "SDN removed. Run ./automation/deploy.sh to restore routes and firewall rules."
 