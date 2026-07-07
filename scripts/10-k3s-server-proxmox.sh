#!/usr/bin/env bash
# Install the k3s server on a Proxmox node, bound to the Tailscale interface
# so agents can join over the tailnet.
#
# Run on the machine that will be the control plane.
set -euo pipefail

TS_IP="$(tailscale ip -4)"

# --node-ip / --advertise-address: cluster traffic goes over Tailscale, not LAN.
# --flannel-iface tailscale0: pod network rides the tailnet, so pods on the
#   remote GPU node can reach pods at home without extra routing.
curl -sfL https://get.k3s.io | sh -s - server \
  --node-ip "${TS_IP}" \
  --advertise-address "${TS_IP}" \
  --flannel-iface tailscale0

echo
echo "Join token (needed by 20-k3s-agent-vast.sh):"
cat /var/lib/rancher/k3s/server/node-token
echo
echo "Server URL for agents: https://${TS_IP}:6443"
