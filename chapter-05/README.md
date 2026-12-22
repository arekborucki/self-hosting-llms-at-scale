# Chapter 5: Inside the inference engine

The mini-labs of chapter 5. Each one runs against a vLLM server at `http://localhost:8000/v1` serving Qwen/Qwen3-4B; the recorded results in each file's header come from one T4 with vLLM 0.24.0.

| File | What it does |
|---|---|
| `minilab-5-1-ttft-short-vs-long.py` | Mini-lab 5.1: time to first token for a short and a long prompt, with a unique prefix per try so the prefix cache cannot hide the prefill. |
| `minilab-5-2-continuous-batching.py` | Mini-lab 5.2: eight requests sent one after another and all at once. |
| `minilab-5-4-prefix-cache.py` | Mini-lab 5.4: the same long prompt sent fresh and repeated, to show the prefix cache. |

Install the client:

```
pip install openai
```
