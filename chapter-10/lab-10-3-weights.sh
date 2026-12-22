#!/bin/bash
# Lab 10.3, run 2: moves the HTTPRoute weights 90/10, 50/50, 0/100 and back to 100/0 under load,
# and samples completions per pod from Prometheus.
# Needs: kubectl -n monitoring port-forward svc/prom-kube-prometheus-stack-prometheus 9092:9090
OUT=results-10-3
mkdir -p "$OUT"
LOG="$OUT/run2-events.txt"
Q='sum by (pod) (increase(vllm:request_success_total{namespace="meridian"}[1m]))'
w() { kubectl patch httproute meridian-gw -n meridian --type=json -p "[{\"op\":\"replace\",\"path\":\"/spec/rules/0/backendRefs/0/weight\",\"value\":$1},{\"op\":\"replace\",\"path\":\"/spec/rules/0/backendRefs/1/weight\",\"value\":$2}]" > /dev/null; echo "$(date +%s) weights blue=$1 green=$2" >> "$LOG"; }
( for i in $(seq 1 64); do echo "t=$(date +%s)"; curl -s -G localhost:9092/api/v1/query --data-urlencode "query=$Q" | grep -o '"pod":"[^"]*"\|"value":\[[^]]*\]'; sleep 15; done ) > "$OUT/run2-split.txt" &
kubectl exec -n meridian bench -- sh -c "nohup vllm bench serve --base-url http://llm-d-inference-gateway.meridian:80 --model Qwen/Qwen3-8B-AWQ --dataset-name prefix_repetition --prefix-repetition-prefix-len 1500 --prefix-repetition-suffix-len 100 --prefix-repetition-num-prefixes 10 --prefix-repetition-output-len 150 --num-prompts 900 --request-rate 1 --seed 90 --temperature 0 --metric-percentiles 50,95 --percentile-metrics ttft,tpot,itl,e2el --goodput ttft:2000 tpot:200 > /tmp/bg2.txt 2>&1 &"
echo "$(date +%s) bench started" >> "$LOG"
sleep 60;  w 90 10
sleep 180; w 50 50
sleep 180; w 0 100
sleep 180; w 100 0
wait
echo "done: run2"
