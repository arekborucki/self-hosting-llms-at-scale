#!/bin/sh
# Lab 8.4: the load sweep against the pipeline-parallel server, run from node 0.
# Usage: sh lab-8-4-sweep.sh <tag> <base_url>, for example: sh lab-8-4-sweep.sh pp2-two-machines http://localhost:8000
TAG=$1; URL=$2
B="vllm bench serve --base-url $URL --model Qwen/Qwen3-8B --dataset-name random --temperature 0 --metric-percentiles 50,95"
S="$B --random-input-len 600 --random-output-len 150 --percentile-metrics ttft,tpot,itl,e2el"
$S --num-prompts 10 --request-rate 1 --seed 11 > ${TAG}_warmup.txt 2>&1
$S --num-prompts 15 --max-concurrency 1 --seed 12 > ${TAG}_single.txt 2>&1
i=20
for p in "0.5 40" "1 80" "2 80" "3 120" "4 160"; do
  set -- $p
  $S --num-prompts $2 --request-rate $1 --goodput ttft:2000 tpot:200 --seed $i > ${TAG}_r$1.txt 2>&1
  i=$((i+1))
done
$B --random-input-len 4000 --random-output-len 150 --num-prompts 5 --max-concurrency 1 --seed 31 > ${TAG}_long.txt 2>&1
grep -HE "Successful|Request throughput|Request goodput|Median TTFT|P95 TTFT|Median TPOT|P95 TPOT" ${TAG}_*.txt
