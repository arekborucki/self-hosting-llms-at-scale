"""Chapter 7, review labs on a Kaggle notebook with two T4s, vLLM 0.24.0.

1. Capacity of the 16-bit Qwen3-8B on two T4s (tensor parallelism), next to
   the 8B AWQ model and the 16-bit 4B pilot on one T4, in the same session.
2. A decode-heavy workload: 100-token prompts, 1,000-token answers,
   one request at a time and eight at a time.

Run in a notebook cell with:  %run lab_review.py
"""
import os
from lab_harness import start_server, show_log, bench

RATES = [("0.5", "40"), ("1", "80"), ("2", "80")]
DECODE = ["--random-input-len", "100", "--random-output-len", "1000",
          "--ignore-eos"]


def capacity(model, tag):
    bench(model, ["--num-prompts", "10", "--request-rate", "1"],
          "warmup.txt")
    print(f"\n===== {tag}: single stream =====", flush=True)
    bench(model, ["--num-prompts", "15", "--max-concurrency", "1"],
          f"{tag}_single.txt")
    for rate, n in RATES:
        print(f"\n===== {tag}: rate {rate} =====", flush=True)
        bench(model, ["--num-prompts", n, "--request-rate", rate,
                      "--goodput", "ttft:2000", "tpot:200"],
              f"{tag}_r{rate}.txt")


def decode_heavy(model, tag):
    for conc, n in [("1", "5"), ("8", "40")]:
        print(f"\n===== {tag}: decode-heavy, concurrency {conc} =====",
              flush=True)
        bench(model, ["--num-prompts", n, "--max-concurrency", conc]
              + DECODE, f"{tag}_decode_c{conc}.txt")


def run(model, tag, extra=[]):
    start_server(model, extra)
    print(f"===== {tag}: log =====")
    show_log()
    capacity(model, tag)
    decode_heavy(model, tag)


os.environ["CUDA_VISIBLE_DEVICES"] = "0"
run("Qwen/Qwen3-8B-AWQ", "8b-awq")
run("Qwen/Qwen3-4B", "4b-fp16")

os.environ["CUDA_VISIBLE_DEVICES"] = "0,1"
run("Qwen/Qwen3-8B", "8b-fp16-tp2",
    ["--tensor-parallel-size", "2", "--gpu-memory-utilization", "0.80"])
