# Chapter 9: Running vLLM on Kubernetes

Manifests and scripts for the labs in chapter 9. Tested on Scaleway Kapsule with Kubernetes 1.37.4, two L4-1-24G GPU nodes, one CPU node, vLLM 0.24.0, and llm-d 1.1. kube-prometheus-stack runs in the namespace `monitoring` as the Helm release `prom`; KEDA and LeaderWorkerSet 1.1 are installed for sections 9.8 and 9.10.

| File | What it does |
|---|---|
| `listing-9-1-deployment.yaml` | Listing 9.1: Qwen3-8B-AWQ on one GPU, with probes, shutdown settings, and the model cache on a volume claim. |
| `pvc-model-cache.yaml` | The ReadWriteOnce claim `model-cache` that listing 9.1 mounts at `/root/.cache` (Lab 9.2). |
| `listing-9-2-service.yaml` | Listing 9.2: a Service for the model server. |
| `deployment-two-replicas.yaml` | The Deployment with two replicas used from Lab 9.4 on. Each pod gets an `emptyDir` at `/root/.cache`, because a ReadWriteOnce claim mounts on one node only. |
| `pool-label.yaml` | The patch from listing 9.3 that adds the label `llm-d.ai/guide: optimized-baseline`, which the router's InferencePool selects. |
| `listing-9-4-leaderworkerset.yaml` | Listing 9.4: Qwen3-8B with pipeline parallelism across two nodes in a LeaderWorkerSet. |
| `listing-9-5-podmonitor.yaml` | Listing 9.5: Prometheus collects the vLLM metrics. |
| `dcgm-servicemonitor.yaml` | Prometheus collects GPU metrics from the DCGM exporter (Lab 9.6). |
| `listing-9-6-scaledobject.yaml` | Listing 9.6: KEDA scales the Deployment between one and two replicas on running requests. |
| `listing-9-7-kserve-llminferenceservice.yaml` | Listing 9.7: the same two replicas as one KServe resource. The labs did not deploy it. |
| `listing-9-8-simulator.yaml` | Listing 9.8: two replicas of the llm-d inference simulator, for practicing without a GPU on a kind cluster. |
| `lab-9-8-deployment-green.yaml` | Lab 9.8: the green Deployment on vLLM 0.25.1 for the blue-green upgrade. |
| `lab-9-8-podmonitor-green.yaml` | Lab 9.8: metrics of the green pods. |
| `lab-9-8-golden-set.py` | Lab 9.8: runs the golden set from `chapter-04/golden_set.jsonl` against an endpoint, one of the upgrade gates. |
| `load-sweep.sh` | The load sweep from 0.5 to 6 requests per second used in the labs, with its own seed for every rate. |

## Order of the steps

Create the namespace:

```
kubectl create namespace meridian
```

Create the model cache claim:

```
kubectl -n meridian apply -f pvc-model-cache.yaml
```

Start one replica (Labs 9.1 to 9.3):

```
kubectl -n meridian apply -f listing-9-1-deployment.yaml
```

Create the Service:

```
kubectl -n meridian apply -f listing-9-2-service.yaml
```

For two replicas (Labs 9.4 and later), replace the Deployment:

```
kubectl -n meridian apply -f deployment-two-replicas.yaml
```

Install the InferencePool resource definition:

```
kubectl apply -f https://github.com/kubernetes-sigs/gateway-api-inference-extension/releases/download/v1.6.2/v1-manifests.yaml
```

Get the values files of the llm-d 1.1 release:

```
git clone -b release-1.1 https://github.com/llm-d/llm-d.git
```

Add the pool label to the model server pods:

```
kubectl -n meridian patch deployment qwen3-8b-awq --patch-file pool-label.yaml
```

Install the router in Standalone Mode, from inside the `llm-d` folder:

```
helm install meridian-router oci://ghcr.io/llm-d/charts/llm-d-router-standalone --version v1.1.0 -n meridian -f guides/recipes/router/base.values.yaml -f guides/optimized-baseline/router/optimized-baseline.values.yaml --set router.proxy.resources.requests.cpu=500m --set router.proxy.resources.requests.memory=2Gi --set router.epp.resources.requests.cpu=500m --set router.epp.resources.requests.memory=1Gi
```

The `--set` options lower the chart's default requests of 4 CPUs and 8 GiB per container, which no node of the lab cluster could fit.

Start the metrics collection:

```
kubectl apply -f listing-9-5-podmonitor.yaml
```

```
kubectl apply -f dcgm-servicemonitor.yaml
```

## Running the benchmarks

The labs run the client in a pod on one of the GPU nodes, with the `vllm/vllm-openai:v0.24.0` image, so that the network path matches the one other pods use. Copy `load-sweep.sh` into that pod and run it with a tag and the base URL, for example the Service:

```
sh load-sweep.sh service http://qwen3-8b-awq.meridian:80
```

or the router:

```
sh load-sweep.sh router http://meridian-router-epp.meridian:80
```

Lab 9.5 compares the router with the Service on the `prefix_repetition` workload: 10 prefixes of 1,500 tokens, suffixes of 100 tokens, up to 150 output tokens, 300 requests at 3 requests per second, seed 50, temperature 0. Restart both vLLM pods before each run, so both runs start with empty prefix caches.

```
vllm bench serve --base-url http://meridian-router-epp.meridian:80 --model Qwen/Qwen3-8B-AWQ --dataset-name prefix_repetition --prefix-repetition-prefix-len 1500 --prefix-repetition-suffix-len 100 --prefix-repetition-num-prefixes 10 --prefix-repetition-output-len 150 --num-prompts 300 --request-rate 3 --seed 50 --temperature 0 --metric-percentiles 50,95 --percentile-metrics ttft,tpot,itl,e2el --goodput ttft:2000 tpot:200
```

`pvc-model-cache.yaml` uses the cluster's default storage class. `listing-9-6-scaledobject.yaml` points at the Prometheus Service of the `prom` release; change `serverAddress` if your release has another name.
