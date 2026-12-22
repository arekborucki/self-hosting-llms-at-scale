---
name: kubernetes-deployment
description: Deploy, route, observe, scale, and upgrade a vLLM model server on Kubernetes - GPU requests, Deployment settings for slow starts and clean shutdowns, model cache volumes, the llm-d router instead of a plain Service, metrics that track load, KEDA autoscaling, and blue-green upgrades with gates. Use when moving a model server onto a cluster, when requests fail during updates, when load is uneven across replicas, or when planning an engine or model upgrade. Based on chapter 9 of "Self-Hosting LLMs at Scale" (Manning).
---

# Kubernetes deployment of a model server

Use this procedure to run vLLM on Kubernetes and change it safely. Every setting below rests on a measurement on the actual cluster.

## 1. Give pods access to GPUs

- Check that the nodes advertise `nvidia.com/gpu` (a device plugin, usually installed by the NVIDIA GPU Operator or by the managed service).
- Request whole GPUs in `resources.limits`. Limit GPUs per namespace with a ResourceQuota, and decide with PriorityClasses which pods keep GPUs when they run short.
- Check the cloud's GPU quota and the node pool's maximum before relying on a node autoscaler.

## 2. Write the Deployment

- Pin the image by exact tag (better, by digest) and the model by a commit hash with `--revision`.
- Mount a memory-backed `emptyDir` at `/dev/shm`.
- Mount the model cache at `/root/.cache`: it holds the weights and the compiled code, so a warm restart skips both. A ReadWriteOnce claim mounts on one node only; with replicas on several nodes, use one volume per replica or an `emptyDir`.
- Startup probe on `/health` with a failure threshold that covers the full model load (for example 60 x 10 s). Readiness on `/health`. Liveness with a generous threshold, because a busy engine must not be restarted.
- Clean shutdown: `--shutdown-timeout` sized to the slowest common request, a `preStop` sleep of about 10 s, and `terminationGracePeriodSeconds` larger than both together.
- On a cluster without spare GPUs, use `maxSurge: 0` and `maxUnavailable: 1`. Run at least two replicas if updates must not interrupt service.

## 3. Measure the deployment

- Run the load sweep from the benchmarking chapter against the pod and compare it with the same server outside Kubernetes.
- Measure cold and warm start times to Ready, and read the compilation time in the startup log.
- Send steady traffic during a rollout and count failed requests, with and without the shutdown settings.

## 4. Route with the llm-d router

- A Service balances connections, so one client with a kept-alive connection can pin its traffic to one pod, and it ignores load and prefix caches.
- Install the InferencePool CRD and the llm-d router in Standalone Mode with the Optimized Baseline values, label the model server pods for the pool, and lower the router's resource requests if the chart's defaults do not fit the nodes.
- Compare the router with the Service on traffic with shared prefixes, same seed, freshly restarted pods: the split of requests per pod, the prefix cache hit rate, and TTFT p95.
- Know the failure mode: FailOpen forwards requests without the Endpoint Picker's decisions when it is down; FailClose rejects them. Alert on Endpoint Picker restarts.

## 5. Observe the right signals

- Collect vLLM metrics with a PodMonitor and GPU metrics from the DCGM exporter.
- GPU utilization reads near 100% far below capacity; it is not a load signal. Use running requests, waiting requests, and KV cache usage, measured at each rate of a load sweep.

## 6. Autoscale only on load signals

- Use KEDA with a Prometheus trigger on running requests (or the router's in-flight requests), with a threshold per replica below the value at the highest rate that met the objective.
- Set a long HPA scale-down window, because a new replica takes minutes, and longer when a new GPU node is needed.

## 7. Upgrade by replacement, behind gates

- Classify the change: model revision, new model, engine version, serving flags, or platform. The first three change the answers.
- Start the new version beside the old one without user traffic. Gates: compare the startup log (kernel, weight memory, KV cache size), run the golden set against its own address, run the load sweep against both versions in the same session.
- If a gate fails, delete the new version. If all pass, move the traffic: blue-green by switching the Service selector (connections kept open can be reset), or by weights in an HTTPRoute (see the gateway chapter). Warm the new version's prefix cache before the switch if a minute of slower first tokens matters.
- Keep the old version until the metrics hold; a rollback moves the traffic back.

## 8. Record the decision

Write into the decision file:
- image digest, model revision, arguments, probe and shutdown settings
- the measured capacity of one replica and of the pool, with the date
- the routing setup and its failure mode
- whether autoscaling is on, its signal and threshold
- the gate results for the next engine release
- the triggers for the next review (peak load near the tested capacity, a new release, a failed test)
