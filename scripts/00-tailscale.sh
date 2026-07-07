#!/usr/bin/env bash
# Install Tailscale and join the tailnet. Run on every machine that
# participates: Proxmox nodes and the GPU host.
#
# Usage: TS_AUTHKEY=tskey-auth-xxxxx ./00-tailscale.sh
set -euo pipefail

if [[ -z "${TS_AUTHKEY:-}" ]]; then
  echo "Set TS_AUTHKEY to a Tailscale auth key (https://login.tailscale.com/admin/settings/keys)" >&2
  exit 1
fi

if ! command -v tailscale >/dev/null 2>&1; then
  curl -fsSL https://tailscale.com/install.sh | sh
fi

# --accept-routes lets this node reach subnet routes advertised elsewhere
# on the tailnet. Harmless if none are advertised.
tailscale up --authkey "${TS_AUTHKEY}" --accept-routes

echo "Tailscale IP: $(tailscale ip -4)"
