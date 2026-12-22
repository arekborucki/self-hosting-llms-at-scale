# Chapter 10: Building the gateway

Manifests, Helm values, and scripts for the labs in chapter 10. Tested on the cluster from chapter 9 (Scaleway Kapsule, Kubernetes 1.37.4, two L4-1-24G GPU nodes) with vLLM 0.24.0, llm-d 1.1, Gateway API v1.7.0, and agentgateway v1.8.1. The setup from `chapter-09/` comes first: the Deployment with two replicas, the pool label, the Standalone router `meridian-router`, and kube-prometheus-stack.

| File | What it does |
|---|---|
| `gateway-params.yaml` | Keeps the Gateway's Service of type ClusterIP (listing 10.1). |
| `gateway.yaml` | The Gateway `llm-d-inference-gateway` with the class `agentgateway` (listing 10.1). |
| `router-gw-values.yaml` | The llm-d router in Gateway Mode with the Optimized Baseline plugins (listing 10.1). |
| `make-keys.sh` | Writes `api-keys-secret.yaml` and `keys.env` with one random key per group. Both files hold secrets and are in `.gitignore`. |
| `auth-policy.yaml` | Listings 10.2 and 10.4: API key authentication, 1,000 requests per minute per group, and the identity headers. |
| `vllm-netpol.yaml` | Listing 10.3: only the Gateway, the routers, and Prometheus reach the vLLM pods. |
| `bench-pod.yaml` | The client pod, with the keys from the Secret `bench-key` as environment variables. |
| `objectives.yaml` | Listing 10.4: the priority classes interactive (100), review (0), and batch (-10). |
| `route-blue.yaml` | The HTTPRoute to the pool `meridian-gw`, created by hand instead of by the chart (Lab 10.2). |
| `router-gw-flow-control-global-strict.yaml` | Lab 10.2: flow control with the `global-strict` fairness policy. |
| `router-gw-flow-control-round-robin.yaml` | Lab 10.2: flow control with round-robin. |
| `router-gw-flow-control-las.yaml` | Lab 10.2 and listing 10.4: flow control with `program-aware-fairness` and the `las` strategy. |
| `epp-timeout-policy.yaml` | Listing 10.4: the Gateway waits 70 seconds for the Endpoint Picker, longer than the 60-second time to live. |
| `lab-10-2-three-groups.sh` | Lab 10.2: employment, litigation, and batch traffic at once. |
| `router-gw-green-values.yaml` | Listing 10.5: the router for the green pool. |
| `vllm-netpol-green.yaml` | Listing 10.5: the NetworkPolicy for the green pods. |
| `route-bluegreen.yaml` | Listing 10.5: one route, two pools, with weights. |
| `lab-10-3-weights.sh` | Lab 10.3: moves the weights under load and samples completions per pod. |
| `pd-modelserver.yaml` | Lab 10.4: one prefill pod and one decode pod with NIXL over TCP and the routing sidecar. |
| `pd-router-values.yaml` | Lab 10.4: the Standalone router with the prefill and decode profiles. |
| `lab-10-5-cancel.sh` | Lab 10.5: requests cancelled by the client, on three paths. |
| `lab-10-5-timeout-stream.sh` | Lab 10.5: a streamed request with a 10-second route timeout. |
| `lab-10-5-timeout-nostream.sh` | Lab 10.5: the same request without streaming. |

Check the kubectl context before every `apply` and `helm` command. All namespaced resources go to `meridian`, except Lab 10.4, which uses `meridian-pd`.

## Gateway Mode (listing 10.1, Lab 10.1)

Install the Gateway API resource definitions:

```
kubectl apply --server-side -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.7.0/standard-install.yaml
```

Install the agentgateway resource definitions:

```
helm upgrade --install agentgateway-crds oci://cr.agentgateway.dev/charts/agentgateway-crds --version v1.8.1 -n agentgateway-system --create-namespace
```

Install agentgateway with inference extension support:

```
helm upgrade --install agentgateway oci://cr.agentgateway.dev/charts/agentgateway --version v1.8.1 -n agentgateway-system --set inferenceExtension.enabled=true
```

Create the Gateway's parameters:

```
kubectl apply -f gateway-params.yaml
```

Create the Gateway:

```
kubectl apply -f gateway.yaml
```

Install the router in Gateway Mode:

```
helm install meridian-gw oci://ghcr.io/llm-d/charts/llm-d-router-gateway --version v1.1.0 -n meridian -f router-gw-values.yaml
```

## Callers and limits (listings 10.2 and 10.3)

Generate the keys:

```
sh make-keys.sh
```

Create the Secret with the keys:

```
kubectl apply -f api-keys-secret.yaml
```

Create the Secret that the client pod reads:

```
kubectl -n meridian create secret generic bench-key --from-env-file=keys.env
```

Apply the policy:

```
kubectl apply -f auth-policy.yaml
```

Apply the NetworkPolicy:

```
kubectl apply -f vllm-netpol.yaml
```

Start the client pod. To place it on a GPU node, as the labs did, add a `nodeSelector` or `nodeName` for one of your GPU nodes:

```
kubectl apply -f bench-pod.yaml
```

Lab 10.1 runs the workload of Lab 9.5 from the client pod, once against `http://meridian-router-epp.meridian:80` and once against `http://llm-d-inference-gateway.meridian:80` with `OPENAI_API_KEY` set to `$KEY_EMPLOYMENT`. Restart both vLLM pods before each run.

## Flow control (listing 10.4, Lab 10.2)

Install the llm-d resource definitions, which include InferenceObjective:

```
kubectl apply -f https://github.com/llm-d/llm-d-router/releases/download/v1.1.0/manifests.yaml
```

Create the priority classes:

```
kubectl apply -f objectives.yaml
```

Replace the chart's route with your own:

```
kubectl apply -f route-blue.yaml
```

Switch the router to one of the flow-control configurations, here `las`:

```
helm upgrade meridian-gw oci://ghcr.io/llm-d/charts/llm-d-router-gateway --version v1.1.0 -n meridian -f router-gw-flow-control-las.yaml
```

Let the Gateway wait longer than the time to live:

```
kubectl apply -f epp-timeout-policy.yaml
```

Run the three groups, with a label for the configuration:

```
sh lab-10-2-three-groups.sh las
```

For the run without flow control, use `router-gw-values.yaml` with `--set httpRoute.create=false`. The Endpoint Picker restarts after every `helm upgrade`, and the objectives have to exist before it starts. The results are in `/tmp` of the client pod, one file per group.

## Moving traffic between versions (listing 10.5, Lab 10.3)

Follow listing 10.5 in the book: scale blue to one replica, start the green Deployment from `chapter-09/lab-9-8-deployment-green.yaml` with `vllm-netpol-green.yaml` and its own router from `router-gw-green-values.yaml`, take the route out of the blue chart, and apply `route-bluegreen.yaml`. Then forward a port to Prometheus:

```
kubectl -n monitoring port-forward svc/prom-kube-prometheus-stack-prometheus 9092:9090
```

and, in a second terminal, run the lab:

```
sh lab-10-3-weights.sh
```

## Prefill and decode (Lab 10.4)

The lab needs both GPUs. Scale the base Deployment to zero:

```
kubectl scale deploy qwen3-8b-awq -n meridian --replicas=0
```

Start the prefill and decode pods:

```
kubectl apply -f pd-modelserver.yaml
```

Install the router for them:

```
helm install pd oci://ghcr.io/llm-d/charts/llm-d-router-standalone --version v1.1.0 -n meridian-pd -f pd-router-values.yaml
```

Run the Lab 10.1 workload from the client pod against `http://pd-epp.meridian-pd.svc.cluster.local:80`. The sidecar's log records `"path":"prefill-decode"` for every split request, and the decode pod's `/metrics` on port 8200 report the NIXL transfers (`vllm:nixl_bytes_transferred`, `vllm:nixl_xfer_time_seconds`). The second run of the lab adds `--block-size=128` to both pods.

Remove the lab:

```
helm uninstall pd -n meridian-pd
```

```
kubectl delete namespace meridian-pd
```

```
kubectl scale deploy qwen3-8b-awq -n meridian --replicas=2
```

## Cancelled requests (Lab 10.5)

Forward a port to one vLLM pod:

```
kubectl -n meridian port-forward pod/<vllm-pod> 8001:8000
```

Forward a port to the Gateway:

```
kubectl -n meridian port-forward svc/llm-d-inference-gateway 8090:80
```

Run the cancellation test through the Gateway with one of the keys from `keys.env`:

```
sh lab-10-5-cancel.sh gateway http://localhost:8090 <key>
```

The lab ran on one replica, so that every request reached the pod whose metrics the script samples. For the timeout part, lower `timeouts.request` of the route to 10 seconds and run `lab-10-5-timeout-stream.sh` and `lab-10-5-timeout-nostream.sh` with a key. Results go to `results-10-5/`.
