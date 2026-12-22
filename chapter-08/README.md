# Chapter 8: Scaling: multi-GPU, multi-node, and disaggregated serving

Scripts for the labs in chapter 8. Tested on a Kaggle notebook with two Tesla T4 GPUs and vLLM 0.24.0.

| File | What it does |
|---|---|
| `multi_gpu_harness.py` | Helpers: `gpu_clean` (listing 8.2), starting a server on one GPU and port, waiting for health, and the mixed-traffic test with its own seeds. |
| `rr_proxy.py` | Listing 8.1: a round-robin router for two vLLM servers on ports 8001 and 8002. |
| `run_labs.py` | Labs 8.1 to 8.5: one replica against two, the router, tensor and pipeline parallelism, the 4-bit model with tensor parallelism, and disaggregated prefill and decode. |
| `lab-8-4-sweep.sh` | Lab 8.4: the load sweep and the long-prompt test against the pipeline-parallel server on two machines. |

Setup in a notebook with two GPUs:

```
!pip install -q vllm==0.24.0 openai nixl
!wget -q https://raw.githubusercontent.com/arekborucki/self-hosting-llms-at-scale/main/chapter-07/lab_harness.py
%run run_labs.py
```

Run `gpu_clean()` before every new server; worker processes from a previous server can keep both cards full. Every benchmark gets its own `--seed`, so repeated prompts do not hit the prefix cache. Results depend on the session; compare layouts measured in the same session.

## Lab 8.4: one model on two machines

Lab 8.4 needs two rented machines and is not part of `run_labs.py`. It ran on two Scaleway L4-1-24G instances (one L4 each) in one private network, with the `vllm/vllm-openai:v0.24.0` image and the 16-bit Qwen3-8B split by pipeline parallelism, without Ray. The commands below use the lab's private address of node 0, 172.16.16.2, and its network interface, `enp2s0`; replace both with yours. Run both containers on the private network only: the traffic between the nodes is not encrypted.

On node 0, the API server and the first stage:

```
docker run --rm --gpus all --network host --ipc host -e NCCL_SOCKET_IFNAME=enp2s0 -e GLOO_SOCKET_IFNAME=enp2s0 -e NCCL_DEBUG=TRACE vllm/vllm-openai:v0.24.0 Qwen/Qwen3-8B --dtype half --max-model-len 8192 --gpu-memory-utilization 0.80 --pipeline-parallel-size 2 --nnodes 2 --node-rank 0 --master-addr 172.16.16.2
```

On node 1, the second stage, without an API server:

```
docker run --rm --gpus all --network host --ipc host -e NCCL_SOCKET_IFNAME=enp2s0 -e GLOO_SOCKET_IFNAME=enp2s0 -e NCCL_DEBUG=TRACE vllm/vllm-openai:v0.24.0 Qwen/Qwen3-8B --dtype half --max-model-len 8192 --gpu-memory-utilization 0.80 --pipeline-parallel-size 2 --nnodes 2 --node-rank 1 --master-addr 172.16.16.2 --headless
```

The vLLM arguments and `NCCL_SOCKET_IFNAME` are the ones recorded in the lab's logs. In node 0's log, `NET/Socket : Using [0]enp2s0` and `Using network Socket` show that NCCL sends the activations over TCP. When node 0 reports `Application startup complete`, run the sweep from node 0, inside a container with the same image:

```
sh lab-8-4-sweep.sh pp2-two-machines http://localhost:8000
```

The comparison with one machine uses one L4-2-24G instance (two L4 cards) and the same server command with `--pipeline-parallel-size 2` and without `--nnodes`, `--node-rank`, and `--master-addr`.
