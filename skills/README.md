# AI skills for Self-Hosting LLMs at Scale

Each folder is a skill: a set of instructions an AI assistant can load to apply one procedure from the book. They follow the Agent Skills format (a folder with a `SKILL.md` file), so they work with assistants that support skills, such as Claude.

| Skill | Chapter | What it does |
|---|---|---|
| `self-hosting-decision` | 1 | Decide whether to self-host or stay on a hosted API |
| `vllm-first-endpoint` | 2 | Serve a model with vLLM, send the first requests, read the metrics |
| `gpu-memory-sizing` | 3 | Estimate weights, KV cache, concurrency, and cost before buying hardware |
| `model-selection` | 4 | Choose a model with a license check, a golden set, and a decision file |
| `vllm-performance-diagnosis` | 5 | Find why an inference server is slow, using prefill, decode, batching, and the KV cache |
| `llm-endpoint-benchmarking` | 6 | Benchmark an endpoint, find its capacity, set an SLO, and tune it |
| `quantization-decision` | 7 | Decide whether and how to quantize a model, check its quality and capacity, and record the choice |
| `multi-gpu-layout` | 8 | Choose and test replicas, tensor or pipeline parallelism, multi-node, or disaggregated prefill and decode |
| `kubernetes-deployment` | 9 | Deploy, route, observe, scale, and upgrade a vLLM model server on Kubernetes |
| `llm-gateway` | 10 | Put a Gateway in front of the router: callers, limits, flow control, weighted rollouts, timeouts, and data protection |

To use a skill, add its folder to your assistant's skills (for example, upload it in Claude's settings or place it in your project's skills directory).
