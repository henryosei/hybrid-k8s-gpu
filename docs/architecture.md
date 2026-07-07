# Architecture notes

## Why the GPU cannot be "shared" into the cluster

Kubernetes device plugins expose hardware that is physically present on a node. There is no mechanism that forwards CUDA calls from a pod on node A to a GPU on node B. Technologies that claim to do this (rCUDA, various GPU-over-fabric products) sit below Kubernetes and are out of scope here. So the design question is never "how do I mount the remote GPU" but "which side of the cluster boundary does the GPU host sit on."

## Pattern A: cluster boundary includes the GPU host

The Vast machine runs a k3s agent and becomes a normal node. Three mechanisms make this behave well:

- The device plugin advertises `nvidia.com/gpu` as an allocatable resource, so the scheduler can count GPUs like it counts CPU and memory.
- The `accelerator=nvidia` label plus a nodeSelector steers GPU pods to the right node.
- The `gpu=true:NoSchedule` taint keeps everything else away. Without it, k3s will happily schedule your monitoring stack onto the machine you pay for by the hour.

Networking rides Tailscale end to end. Both k3s server and agent bind to their Tailscale IPs and flannel uses `tailscale0`, so pod-to-pod traffic between home and cloud is encrypted by WireGuard without any extra configuration.

Costs of this pattern: the agent needs a VM-style instance (most Vast offers are containers and cannot run k3s), cluster upgrades now involve a machine you may destroy next week, and node churn is noisy if you rent GPUs by the hour.

## Pattern B: cluster boundary excludes the GPU host

The GPU host runs vLLM in Docker, bound to its Tailscale IP. Workloads in the cluster call it over HTTP like any external dependency. Tailscale ACLs can restrict which nodes may reach port 8000.

Costs of this pattern: no Kubernetes lifecycle management for the GPU workload (no scheduling, no restarts beyond Docker's, no kubectl logs), and service discovery is manual (a Tailscale MagicDNS name or a plain IP in a ConfigMap).

## Choosing

Rent-by-the-hour inference: Pattern B. The GPU host is cattle; keep it out of the cluster.

Training jobs, batch pipelines, anything needing Kubernetes-native scheduling and observability: Pattern A, ideally with a longer-lived GPU instance.
