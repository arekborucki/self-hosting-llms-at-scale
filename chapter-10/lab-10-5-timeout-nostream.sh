#!/bin/bash
# Lab 10.5, second part: the same request without streaming.
# Needs the port-forwards listed in lab-10-5-cancel.sh.
# usage: lab-10-5-timeout-nostream.sh <api_key>
KEY=$1
OUT=results-10-5
mkdir -p "$OUT"
M=http://localhost:8001/metrics
BODY='{"model":"Qwen/Qwen3-8B-AWQ","messages":[{"role":"user","content":"Explain employment contract law in detail. /no_think"}],"max_tokens":2000,"ignore_eos":true,"stream":false}'
( for t in $(seq 0 60); do echo "t=$t $(curl -s $M | grep -E '^vllm:num_requests_running' | awk '{print $2}')"; sleep 1; done ) > "$OUT/timeout-ns-trace.txt" &
curl -s -N localhost:8090/v1/chat/completions -H "Authorization: Bearer $KEY" -H "Content-Type: application/json" -d "$BODY" -D "$OUT/timeout-ns-headers.txt" -o "$OUT/timeout-ns-body.txt" -w "code %{http_code} time %{time_total} exit_reason %{errormsg}\n" > "$OUT/timeout-ns-client.txt"
echo "curl exit $?" >> "$OUT/timeout-ns-client.txt"
grep -c '^data:' "$OUT/timeout-ns-body.txt" >> "$OUT/timeout-ns-client.txt"
tail -c 300 "$OUT/timeout-ns-body.txt" >> "$OUT/timeout-ns-client.txt"
wait
echo "done: timeout-ns"
