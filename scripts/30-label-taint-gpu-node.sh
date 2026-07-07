#!/usr/bin/env bash
# Label and taint the GPU node so only GPU workloads land on it.
# Run from any machine with kubectl access to the cluster.
#
# Usage: ./30-label-taint-gpu-node.sh <gpu-node-name>
set -euo pipefail

NODE="${1:?Usage: $0 <gpu-node-name>  (find it with: kubectl get nodes)}"

kubectl label node "${NODE}" accelerator=nvidia --overwrite

# NoSchedule: ordinary pods without the toleration never get placed here,
# so the expensive rented GPU node is not filled with cluster housekeeping.
kubectl taint node "${NODE}" gpu=true:NoSchedule --overwrite

# Device plugin daemonset: makes the GPU allocatable as nvidia.com/gpu.
kubectl apply -f https://raw.githubusercontent.com/NVIDIA/k8s-device-plugin/v0.17.0/deployments/static/nvidia-device-plugin.yml

echo "Verify the GPU is allocatable (may take a minute):"
echo "  kubectl describe node ${NODE} | grep -A5 Allocatable"
