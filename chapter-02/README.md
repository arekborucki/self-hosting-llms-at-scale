# Chapter 2: Building your first vLLM endpoint

The listings of chapter 2, one file each. They run in a notebook or on a machine with one GPU, with vLLM 0.24.0 and Qwen/Qwen3-4B.

| File | What it does |
|---|---|
| `listing-2-1-starting-the-vllm-server-from.py` | Listing 2.1: starts `vllm serve` in the background and writes its log to `vllm.log`. |
| `listing-2-2-sending-a-chat-completion-request.py` | Listing 2.2: sends one chat completion request with the OpenAI client. |
| `listing-2-3-streaming-an-answer-as-it.py` | Listing 2.3: streams an answer as it is generated. |
| `listing-2-4-comparing-two-temperatures-over-a.py` | Listing 2.4: asks the same question five times at temperature 0.1 and five times at 1.2. |
| `listing-2-5-sending-sixteen-requests-through-eight.py` | Listing 2.5: sends sixteen requests through eight concurrent workers. |
| `listing-2-6-reading-the-metrics-while-requests.py` | Listing 2.6: reads the running and waiting requests and the KV cache usage from `/metrics` while requests run. |

Install the packages:

```
pip install vllm==0.24.0 openai
```

Start the server with listing 2.1 and wait until `vllm.log` shows `Application startup complete` before running the other listings; they call the server at `http://localhost:8000/v1`.
