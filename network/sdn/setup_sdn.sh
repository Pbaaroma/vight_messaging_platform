#!/bin/bash
# =====================================================================
# setup_sdn.sh - put an SDN switch (Open vSwitch) in front of the router
# =====================================================================
# BEFORE:  client ---[Docker bridge vight-client-net]--- router --- api
# AFTER:   client ---[OVS bridge br-sdn, driven by Ryu]--- router --- api
#          (a second test client, vight-client-b, is added so you can block
#           one client while the other keeps working)
#
# IP addresses do NOT change (172.25.10.x), so the team's existing iptables
# firewall in the router container keeps matching exactly as before.
#
# Run AFTER ./automation/deploy.sh (deploy.sh re-attaches the Docker client
# network, and this script removes it again). Safe to re-run.
# Undo with ./network/sdn/teardown_sdn.sh
#
# Needs: sudo, docker, openvswitch-switch (provides ovs-vsctl + ovs-docker)
set -euo pipefail
 
BRIDGE="br-sdn"
CONTROLLER="tcp:127.0.0.1:6653"      # where Ryu listens (vight_blocker.py)
DOCKER_CLIENT_NET="vight-client-net" # the Docker network we replace with OVS
IFACE="ovs0"                         # name of the new NIC inside each container
 
ROUTER="vight-router"
ROUTER_IP="172.25.10.2/24"
ROUTER_GW="172.25.10.2"              # clients use the router as default gateway
 
CLIENT_A="vight-client-test"         # the team's existing test client
CLIENT_A_IP="172.25.10.3/24"
CLIENT_B="vight-client-b"            # new second client (created below)
CLIENT_B_IP="172.25.10.4/24"
 
# ---- sanity checks ---------------------------------------------------
if [ "$(id -u)" -ne 0 ]; then
    echo "Run with sudo:  sudo $0"; exit 1
fi
for cmd in docker ovs-vsctl ovs-docker; do
    command -v "$cmd" >/dev/null || { echo "Missing: $cmd (sudo apt install openvswitch-switch)"; exit 1; }
done
for c in "$ROUTER" "$CLIENT_A"; do
    if [ "$(docker inspect -f '{{.State.Running}}' "$c" 2>/dev/null)" != "true" ]; then
        echo "ERROR: $c is not running. Run ./automation/deploy.sh first."; exit 1
    fi
done
 
# ---- 1. create the OVS bridge and point it at the Ryu controller -------
ovs-vsctl --may-exist add-br "$BRIDGE"
ovs-vsctl set bridge "$BRIDGE" protocols=OpenFlow13
# fail-mode secure: if Ryu is down, the switch does NOT fall back to
# "forward everything" (fail-secure vs fail-open is a good experiment).
ovs-vsctl set-fail-mode "$BRIDGE" secure
ovs-vsctl set-controller "$BRIDGE" "$CONTROLLER"
 
# ---- 2. clean up stale ports (left behind when a container restarted) ---
for port in $(ovs-vsctl list-ports "$BRIDGE"); do
    ip link show "$port" >/dev/null 2>&1 || ovs-vsctl --if-exists del-port "$BRIDGE" "$port"
done
 
# ---- helper: take a container off the Docker client network ------------
detach_docker_net() {
    if docker inspect -f '{{json .NetworkSettings.Networks}}' "$1" | grep -q "\"$DOCKER_CLIENT_NET\""; then
        docker network disconnect "$DOCKER_CLIENT_NET" "$1"
    fi
}
 
# ---- helper: plug a container into the OVS bridge (skip if already) ----
attach_ovs() {
    local container="$1" ip="$2" gateway="${3:-}"
    local existing
    existing=$(ovs-vsctl --data=bare --no-heading --columns=name find interface external_ids:container_id="$container")
  if [ -n "$existing" ]; then
    if docker exec "$container" ip link show "$IFACE" >/dev/null 2>&1; then
        echo "[OK] $container already attached to $BRIDGE"
        return
    fi

    echo "[RECOVERY] Removing stale SDN port for $container"
    ovs-docker del-port "$BRIDGE" "$IFACE" "$container" || true
fi
    if [ -n "$gateway" ]; then
        ovs-docker add-port "$BRIDGE" "$IFACE" "$container" --ipaddress="$ip" --gateway="$gateway"
    else
        ovs-docker add-port "$BRIDGE" "$IFACE" "$container" --ipaddress="$ip"
    fi
    echo "[OK] $container attached to $BRIDGE as $ip"
}
 
# ---- 3. create the second test client if it doesn't exist --------------
if ! docker inspect "$CLIENT_B" >/dev/null 2>&1; then
    docker run -d --name "$CLIENT_B" --network none --restart unless-stopped \
        alpine:3.20 sleep infinity >/dev/null
    echo "[OK] created $CLIENT_B"
elif [ "$(docker inspect -f '{{.State.Running}}' "$CLIENT_B")" != "true" ]; then
    docker start "$CLIENT_B" >/dev/null
fi
 
# ---- 4. move router + clients from the Docker bridge onto OVS ----------
detach_docker_net "$ROUTER"
detach_docker_net "$CLIENT_A"
 
attach_ovs "$ROUTER"   "$ROUTER_IP"
attach_ovs "$CLIENT_A" "$CLIENT_A_IP" "$ROUTER_GW"
attach_ovs "$CLIENT_B" "$CLIENT_B_IP" "$ROUTER_GW"
 
echo ""
echo "SDN switch ready. Start Ryu (vight_blocker.py) if it isn't running, then:"
echo "  sudo ovs-vsctl show"
echo "  docker exec $CLIENT_A ping -c 2 172.25.10.2"
 