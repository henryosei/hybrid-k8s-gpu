#!/usr/bin/env bash
# Join the GPU host to the cluster as a k3s agent over Tailscale, then
# install the NVIDIA device plugin so the GPU shows up as nvidia.com/gpu.
#
# Requires a VM-style Vast.ai offer (or privileged instance with systemd);
# plain container offers cannot run a k3s agent. NVIDIA drivers must already
# be installed (Vast images ship with them).
#
# Usage:
#   K3S_URL=https://<server-tailscale-ip>:6443 \
#   K3S_TOKEN=<node-token from 10-k3s-server-proxmox.sh> \
#   ./20-k3s-agent-vast.sh
set -euo pipefail

: "${K3S_URL:?Set K3S_URL to https://<server-tailscale-ip>:6443}"
: "${K3S_TOKEN:?Set K3S_TOKEN to the server node-token}"

TS_IP="$(tailscale ip -4)"

# nvidia-container-toolkit lets containerd launch GPU containers. k3s
# detects the nvidia runtime automatically when the toolkit is present.
if ! command -v nvidia-ctk >/dev/null 2>&1; then
  distribution=$(. /etc/os-release; echo "${ID}${VERSION_ID}")
  curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey \
    | gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
  curl -fsSL "https://nvidia.github.io/libnvidia-container/${distribution}/libnvidia-container.list" \
    | sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' \
    > /etc/apt/sources.list.d/nvidia-container-toolkit.list
  apt-get update && apt-get install -y nvidia-container-toolkit
fi

curl -sfL https://get.k3s.io | K3S_URL="${K3S_URL}" K3S_TOKEN="${K3S_TOKEN}" sh -s - agent \
  --node-ip "${TS_IP}" \
  --flannel-iface tailscale0

echo "Agent joined. From a machine with kubectl, verify with:"
echo "  kubectl get nodes -o wide"
echo "Then run scripts/30-label-taint-gpu-node.sh and deploy the device plugin:"
echo "  kubectl apply -f https://raw.githubusercontent.com/NVIDIA/k8s-device-plugin/v0.17.0/deployments/static/nvidia-device-plugin.yml"
