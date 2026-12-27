# Lab 6 — Serving cost

Model: `qwen2.5:3b`. Laptop: CPU, 8 GB reported by the selection script, no NVIDIA GPU detected.

| Run | Concurrency | Median TTFT (s) | Worst TTFT (s) | Aggregate tokens/s | Estimated USD / 1M tokens |
|---|---:|---:|---:|---:|---:|
| Laptop, default benchmark | 1 | 0.07 | 0.38 | 15.7 | N/A |
| Laptop, default benchmark | 4 | 11.18 | 13.17 | 16.9 | N/A |
| Local cloud-size, 2 vCPU / 4 GiB | 1 | 0.72 | 0.80 | 2.0 | 30.32 |
| Local cloud-size, 2 vCPU / 4 GiB | 4 | 18.59 | 29.75 | 2.5 | 23.56 |

The cloud-size image reached `/v1/models` in 74.629 seconds. This is endpoint readiness; model loading on the first generation can take longer. The run was local and incurred no cloud charge.

Price assumption: the lab's Azure Container Apps reference of USD 0.216/hour for 2 vCPU and 4 GiB while running. The benchmark computes USD per million tokens as hourly price / (aggregate tokens/s × 3600) × 1,000,000, using unrounded throughput.

Laptop: 8 requests per level, max 128 tokens. Cloud-size: 4 requests per level, max 32 tokens. These settings differ, and Minikube was also running, so the comparison includes possible resource contention.

A hosted API can be cheaper at low or intermittent usage when its per-token charges are below the cost of keeping a server running.
