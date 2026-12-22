#!/bin/bash
# Lab 10.5, second part: one streamed request for 2,000 tokens with the route timeout lowered to 10 s.
# Needs the port-forwards listed in lab-10-5-cancel.sh.
# usage: lab-10-5-timeout-stream.sh <api_key>
KEY=$1
OUT=results-10-5
mkdir -p "$OUT"
M=http://localhost:8001/metrics
BODY='{"model":"Qwen/Qwen3-8B-AWQ","messages":[{"role":"user","content":"Explain employment contract law in detail. /no_think"}],"max_tokens":2000,"ignore_eos":true,"stream":true}'
( for t in $(seq 0 60); do echo "t=$t $(curl -s $M | grep -E '^vllm:num_requests_running' | awk '{print $2}')"; sleep 1; done ) > "$OUT/timeout-trace.txt" &
curl -s -N localhost:8090/v1/chat/completions -H "Authorization: Bearer $KEY" -H "Content-Type: application/json" -d "$BODY" -D "$OUT/timeout-headers.txt" -o "$OUT/timeout-body.txt" -w "code %{http_code} time %{time_total} exit_reason %{errormsg}\n" > "$OUT/timeout-client.txt"
echo "curl exit $?" >> "$OUT/timeout-client.txt"
grep -c '^data:' "$OUT/timeout-body.txt" >> "$OUT/timeout-client.txt"
tail -c 300 "$OUT/timeout-body.txt" >> "$OUT/timeout-client.txt"
wait
echo "done: timeout"
