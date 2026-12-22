# Runs the golden set from chapter-04/golden_set.jsonl against a vLLM endpoint.
# Usage: BASE_URL=http://localhost:8080/v1 OUT=answers.jsonl GOLDEN=../chapter-04/golden_set.jsonl python lab-9-8-golden-set.py
import json, os, time
from openai import OpenAI

client = OpenAI(base_url=os.environ["BASE_URL"], api_key="x")
MODEL = os.environ.get("MODEL", "Qwen/Qwen3-8B-AWQ")
OUT = os.environ["OUT"]

SYSTEM = ("You are a helpful assistant for a law firm. "
          "Be concise. If the answer is not in the "
          "provided text or is uncertain, say so.")

GOLDEN = os.environ.get("GOLDEN", "golden_set.jsonl")

results = []
for line in open(GOLDEN):
    item = json.loads(line)
    start = time.perf_counter()
    r = client.chat.completions.create(
        model=MODEL,
        messages=[
            {"role": "system", "content": SYSTEM},
            {"role": "user", "content": item["prompt"]},
        ],
        temperature=0,
        max_tokens=512,
        extra_body={"chat_template_kwargs": {"enable_thinking": False}},
    )
    results.append({
        "id": item["id"],
        "prompt": item["prompt"],
        "criteria": item["criteria"],
        "answer": r.choices[0].message.content,
        "tokens": r.usage.completion_tokens,
        "seconds": round(time.perf_counter() - start, 2),
    })

with open(OUT, "w") as f:
    for row in results:
        f.write(json.dumps(row) + "\n")
print(f"{len(results)} answers written to {OUT}")
