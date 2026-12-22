# self-hosting-llms-at-scale
Code, labs, and datasets for the Manning book "Self-Hosting LLMs at Scale: Deploying and Serving Models with vLLM and Kubernetes"

| Folder | Contents |
|---|---|
| [chapter-02/](chapter-02/) | Building your first vLLM endpoint: server launch, requests, streaming, metrics |
| [chapter-03/](chapter-03/) | Sizing the hardware: spreadsheet for GPU memory, KV cache, and monthly cost |
| [chapter-04/](chapter-04/) | Choosing the right model: golden set, harness, blind review script |
| [chapter-05/](chapter-05/) | Inside the inference engine: mini-labs for TTFT, continuous batching, prefix caching |
| [chapter-06/](chapter-06/) | Benchmarking and tuning: load sweeps, goodput, tuning, long-context labs |
| [chapter-07/](chapter-07/) | Quantizing large models: lab harness, all configurations from tables 7.2 and 7.4, FP8 KV cache check |
| [chapter-08/](chapter-08/) | Scaling: multi-GPU layouts, a round-robin router, disaggregated prefill and decode |
| [chapter-09/](chapter-09/) | Running vLLM on Kubernetes: Deployment, Service, llm-d router, metrics, KEDA, LeaderWorkerSet, blue-green upgrade |
| [chapter-10/](chapter-10/) | Building the gateway: agentgateway in Gateway Mode, API keys, flow control, weighted rollouts, prefill and decode over TCP, cancellation |
| [skills/](skills/) | AI skills for chapters 1-10: procedures from the book packaged for AI assistants |
