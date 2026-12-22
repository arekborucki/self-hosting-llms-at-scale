#!/bin/bash
# Lab 10.2: three groups at once through the Gateway, from the bench pod.
# Run it once per router configuration; results land in /tmp of the bench pod.
# usage: lab-10-2-three-groups.sh <config-label>
C=$1
B="vllm bench serve --base-url http://llm-d-inference-gateway.meridian:80 --model Qwen/Qwen3-8B-AWQ --dataset-name random --temperature 0 --metric-percentiles 50,95 --percentile-metrics ttft,tpot,itl,e2el --goodput ttft:2000 tpot:200"
kubectl exec -n meridian bench -- sh -c "OPENAI_API_KEY=\$KEY_EMPLOYMENT nohup $B --random-input-len 800 --random-output-len 150 --request-rate 2 --num-prompts 240 --seed 101 > /tmp/$C-employment.txt 2>&1 &"
kubectl exec -n meridian bench -- sh -c "OPENAI_API_KEY=\$KEY_LITIGATION nohup $B --random-input-len 6000 --random-output-len 150 --request-rate 0.5 --num-prompts 60 --seed 102 > /tmp/$C-litigation.txt 2>&1 &"
kubectl exec -n meridian bench -- sh -c "OPENAI_API_KEY=\$KEY_BATCH nohup $B --random-input-len 2000 --random-output-len 300 --request-rate 1 --num-prompts 120 --seed 103 > /tmp/$C-batch.txt 2>&1 &"
echo "$(date +%s) started: $C"
