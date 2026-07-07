# hybrid-k8s-gpu

Extend a homelab Kubernetes cluster with a rented cloud GPU, connected over Tailscale.

This repo documents two working patterns for the same problem: you run Kubernetes on Proxmox at home, you rent a GPU server on Vast.ai (or any GPU cloud), and you want your workloads to use that GPU securely without exposing anything to the public internet.

The short answer that motivated this project: Kubernetes cannot lend a GPU from one node to another the way it shares storage. A GPU workload has to run on the physical machine where the GPU lives. So you either bring that machine into the cluster, or you talk to it as an external service.

## Pattern A: GPU worker node

The GPU host joins the cluster as a real worker node over Tailscale. Kubernetes schedules GPU pods onto it natively.

```text
Proxmox k3s control plane
  <- Tailscale private network ->
Vast.ai GPU host (k3s agent)
  -> NVIDIA GPU exposed as nvidia.com/gpu
```

Use this when you want Kubernetes to manage the GPU workload lifecycle: training jobs, batch inference, anything you want scheduled, restarted, and observed like the rest of the cluster.

Setup order:

1. `scripts/00-tailscale.sh` on every machine (Proxmox nodes and the GPU host)
2. `scripts/10-k3s-server-proxmox.sh` on the control plane node
3. `scripts/20-k3s-agent-vast.sh` on the GPU host
4. `scripts/30-label-taint-gpu-node.sh` from any machine with kubectl access
5. `kubectl apply -f k8s/gpu-test-pod.yaml` to verify the GPU is schedulable
6. `kubectl apply -f k8s/vllm-deployment.yaml` for a real workload

The taint keeps ordinary workloads on the Proxmox nodes. Only pods that tolerate `gpu=true:NoSchedule` and select `accelerator=nvidia` land on the GPU host.

## Pattern B: private inference API

Skip Kubernetes on the GPU host entirely. Run vLLM (or Ollama, Triton, your own service) in Docker on the Vast machine and call it from the cluster over Tailscale with plain HTTP.

```text
Proxmox k8s workloads
  -> HTTP over Tailscale ->
Vast.ai GPU host running vLLM in Docker
```

Use this when all you need is LLM inference. The GPU server becomes an elastic backend you can resize, replace, or shut down at night without touching your cluster. In practice this is the pattern I reach for first.

Setup:

1. `scripts/00-tailscale.sh` on the GPU host
2. `docker compose up -d` in `alt/inference-api/` on the GPU host
3. `alt/inference-api/query-example.sh` from anywhere on the tailnet

## A note on Vast.ai instance types

Most Vast.ai offers are Docker containers, not VMs. A k3s agent needs to manage its own containers, so Pattern A requires a VM offer or an instance type that allows privileged mode and systemd. Pattern B works on ordinary container instances, which is another reason it is the simpler default.

## Requirements

- A Tailscale account (the free tier is enough)
- k3s on the Proxmox side (scripts install it)
- A GPU host with NVIDIA drivers already installed (Vast.ai images ship with them)
- kubectl access to the control plane

## Repo layout

```text
scripts/     numbered setup scripts, run in order
k8s/         manifests for Pattern A (test pod, vLLM deployment, service)
alt/         Pattern B: docker compose for the standalone inference API
docs/        longer notes on the architecture and the tradeoffs
```

## License

MIT. See LICENSE.
