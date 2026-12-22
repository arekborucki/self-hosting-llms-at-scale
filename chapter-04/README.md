# Chapter 4: Choosing the right model

The golden set and the scripts of chapter 4.

| File | What it does |
|---|---|
| `golden_set.jsonl` | The 20 questions of Meridian's golden set, each with an ID, a category, the prompt, and the criteria a reviewer applies. |
| `listing-4-1-running-the-golden-set-against.py` | Listing 4.1: runs the golden set against a vLLM endpoint at temperature 0 and writes the answers to a file. |
| `review_answers.py` | Shows the answers of several candidate models for each question in the terminal, in a random order with the model names hidden, records pass or fail against the criteria in `golden_set_verdicts.csv`, and reveals the names in the results. |

Install the client:

```
pip install openai
```

Start a vLLM server with the candidate model first; listing 4.1 calls it at `http://localhost:8000/v1`. Chapters 7 and 9 reuse the same golden set as a quality gate.
