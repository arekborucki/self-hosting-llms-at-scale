---
name: llm-gateway
description: Put a Gateway in front of the llm-d router for a self-hosted model - authenticate callers, set identity and priority headers, limit use per caller, order requests with flow control and a fairness policy, move traffic between versions with HTTPRoute weights, set timeouts, and keep confidential data out of logs and shared caches. Use when several teams or customers share one model server, when interactive and batch traffic compete, or when rolling out a new engine or model behind a gateway. Based on chapter 10 of "Self-Hosting LLMs at Scale" (Manning).
---

# Gateway for a self-hosted model

Use this procedure to add a Gateway in front of the llm-d router and configure it for several tenants. Every threshold below comes from a measurement on the actual pool.

## 1. Install Gateway Mode and measure its cost

- Install the Gateway API CRDs, a Gateway implementation with inference extension support (for example agentgateway), a Gateway, and the llm-d router chart in Gateway Mode with the same plugins as the Standalone router.
- Keep the Gateway's Service internal unless clients outside the cluster need it.
- Run the same workload, same seed, freshly restarted pods, through the Standalone router and through the Gateway with authentication and limits switched on. Compare TTFT p50 and p95, ITL p95, and goodput. Check that the HTTPRoute is `Accepted` and `ResolvedRefs`.

## 2. Identify every caller

- Authenticate at the Gateway: user tokens from the identity provider for interactive clients, API keys for services. Store the tenant (for example the team or practice group) as a claim or as key metadata.
- Remove every flow-control and routing header that clients may send, including older aliases, and set the fairness ID and the objective from the credentials. A client must never choose its own priority.
- Restrict ingress to the model server pods with a NetworkPolicy, so that only the Gateway, the routers, and monitoring reach them.

## 3. Limit use per caller

- Request limits per tenant are cheap and work on any route. Token limits need the gateway to parse requests, which some gateways do only for their own AI backends; check whether a route to an InferencePool counts tokens before relying on them.
- Concurrency limits bound sequences in the batch, not KV cache; long requests hold their slots longer.

## 4. Order requests with flow control

- Define priority classes with InferenceObjective resources (for example interactive, review, batch) before the Endpoint Picker starts.
- Switch on the `flowControl` feature gate, a saturation detector, and one priority band per class with a queue limit and a fairness policy.
- Start the concurrency threshold below the running requests per replica at which the pool still met its objective in a load sweep, then compare several values at loads near capacity.
- Choose the fairness policy deliberately: one that counts requests gives more capacity to tenants with long requests; one that counts tokens divides work more evenly. Alpha policies need `--allow-experimental-plugins`.
- Set each band's time to live from the latency budget (a few times the TTFT objective for interactive traffic, minutes for batch) and the band's queue limit from the measured completion rate times the time to live.
- Make the gateway's wait for the Endpoint Picker longer than the longest time to live, and the route timeout longer still.
- Measure under overload: TTFT and TPOT per tenant, queue wait per band and tenant, and the requests rejected with `rejected-ttl-expired`. Run more than once before drawing conclusions about close results.

## 5. Move traffic between versions with weights

- Run the new version as a second pool with its own router and NetworkPolicy, pass the gates from the Kubernetes deployment procedure, and put both pools in one HTTPRoute with weights.
- Move the weights in steps and compare each pool's metrics at every step; note how many requests each percentile rests on. A rollback sets the weights back.
- Expect higher first-token times on the new pool until its prefix cache fills.

## 6. Check timeouts, cancellation, and streaming

- Find where each timeout on the path stops counting (response headers, whole response, idle time between chunks). Every timeout must exceed the longest TTFT the service promises, and those that cover the whole response must exceed the longest answer.
- Test that a client's cancellation reaches vLLM through every proxy on the path, for each HTTP version the clients use: the running-requests gauge must fall when clients disconnect.
- Retry at the gateway only responses that show a request never started; leave timeouts and 429 responses to the client.
- Make sure no proxy buffers or compresses streamed responses.

## 7. Consider prefill and decode split only with a fast network

- Measure the KV transfer cost before splitting: KV bytes per token times prompt length, against the bandwidth between nodes. Without RDMA, transfers queue and TTFT and goodput suffer; compare against whole replicas on the same cards.

## 8. Protect confidential data

- Log metadata only, never request or response bodies, unless a reviewed decision says otherwise.
- Do not share an answer cache across tenants. Isolate the prefix cache between tenants with a secret, random `cache_salt` per tenant that the gateway sets and clients cannot override; rotate it with other secrets.
- Put cheap checks (size limits, patterns for identifiers) in the gateway; add a guard model only with GPU capacity for it.
- Patch the gateway and any model gateway (such as LiteLLM) on the same schedule as the model server.

## 9. Record the decision

Write into the decision file:
- the gateway implementation and versions, and how each client type authenticates
- the identity headers, priority classes, fairness policy, concurrency threshold, times to live, and queue limits, each with the lab that measured it
- the timeouts on the path and the rollout procedure
- logging, cache isolation, and guardrail settings
- the triggers for review: a new model, new hardware, a new version of the engine, router, or gateway, and a quarterly check of the limits
