# Chapter 7: Quantizing large models

Scripts for the labs in chapter 7. Tested on a Kaggle notebook with Tesla T4 GPUs and vLLM 0.24.0.

| File | What it does |
|---|---|
| `lab_harness.py` | Helper functions: start the server, read the startup log, run the golden set from chapter 4, run the load sweep from chapter 6. `run_all` is listing 7.5. |
| `run_labs.py` | Labs 7.1 to 7.4: every configuration from tables 7.2 and 7.4, plus the 16-bit 8B baseline on two T4s. |
| `kv_cache_fp8_check.py` | Checks whether the card accepts an 8-bit KV cache (it does not on a T4). |
| `long_prompts.py` | Lab 7.5: 4,000-token prompts for the 16-bit 4B and the 8B AWQ model. |
| `lab_review.py` | The later session: the 16-bit 8B model on two T4s (tables 7.3 and 7.4), and a decode-heavy workload with 100-token prompts and 1,000-token answers for the 16-bit 4B, the 8B AWQ, and the 16-bit 8B model. |

Setup in a notebook:

```
!pip install -q vllm==0.24.0 openai
%run run_labs.py
```

For the later session, run `%run lab_review.py` in a notebook with two T4s. The 16-bit 8B model on two T4s needs `--gpu-memory-utilization 0.80`, because the default leaves too little memory for CUDA graph capture on that setup.

Judge the golden set answers by hand with `print_answers("8b-awq")` and the strict rule from chapter 4. Results depend on the session; compare configurations measured in the same session.
