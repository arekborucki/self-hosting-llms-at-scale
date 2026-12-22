#!/bin/bash
# Lab 10.5: 10 streamed requests cut by the client after 3 s and 10 that run to the end,
# while vLLM's running and waiting gauges are sampled every second.
# Needs: kubectl -n meridian port-forward pod/<one vLLM pod> 8001:8000
#   and, for the Gateway path: kubectl -n meridian port-forward svc/llm-d-inference-gateway 8090:80
# usage: lab-10-5-cancel.sh <label> <base_url> [api_key]
LABEL=$1
URL=$2
KEY=$3
OUT=results-10-5
mkdir -p "$OUT"
M=http://localhost:8001/metrics
AUTH=()
if [ -n "$KEY" ]; then AUTH=(-H "Authorization: Bearer $KEY"); fi
BODY='{"model":"Qwen/Qwen3-8B-AWQ","messages":[{"role":"user","content":"Explain employment contract law in detail. /no_think"}],"max_tokens":600,"ignore_eos":true,"stream":true}'
sample() { curl -s "$M" | grep -E '^vllm:(num_requests_running|num_requests_waiting|kv_cache_usage_perc|request_success_total)'; }
sample > "$OUT/$LABEL-before.txt"
( for t in $(seq 0 60); do echo "t=$t"; sample | grep -E 'running|waiting|kv_cache'; sleep 1; done ) > "$OUT/$LABEL-trace.txt" &
for i in $(seq 1 10); do
  curl -s -N --max-time 3 "$URL/v1/chat/completions" "${AUTH[@]}" -H "Content-Type: application/json" -d "$BODY" -o /dev/null -w "cancel $i %{http_code} %{time_total}\n" >> "$OUT/$LABEL-clients.txt" &
done
for i in $(seq 1 10); do
  curl -s -N "$URL/v1/chat/completions" "${AUTH[@]}" -H "Content-Type: application/json" -d "$BODY" -o /dev/null -w "full $i %{http_code} %{time_total}\n" >> "$OUT/$LABEL-clients.txt" &
done
wait
sample > "$OUT/$LABEL-after.txt"
echo "done: $LABEL"
