# Route Two Paths To Two Services — Solution

You solve this lab with `nano` and `kubectl apply`. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check passes as you finish its task.

## Step 1: look at the starting state

```sh
kubectl -n starfleet-168-010-02-01 get gateway edge
kubectl -n starfleet-168-010-02-01 get services
edge=$(kubectl -n envoy-gateway-system get service -l gateway.envoyproxy.io/owning-gateway-name=edge,gateway.envoyproxy.io/owning-gateway-namespace=starfleet-168-010-02-01 -o jsonpath='{.items[0].metadata.name}')
kubectl -n starfleet-168-010-02-01 exec probe -- curl -s -o /dev/null -w '%{http_code}\n' http://$edge.envoy-gateway-system/bridge/
```

The Gateway is `PROGRAMMED True`, both Services exist, and the request gets `404`: no route exists yet.

## Step 2: write the HTTPRoute (checks `route-accepted`, `bridge-path` and `scout-path`)

Write `fleet-route.yaml` in `nano`:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: fleet
  namespace: starfleet-168-010-02-01
spec:
  parentRefs:
  - name: edge
  rules:
  - matches:
    - path:
        type: PathPrefix
        value: /bridge
    backendRefs:
    - name: bridge
      port: 80
  - matches:
    - path:
        type: PathPrefix
        value: /scout
    backendRefs:
    - name: scout
      port: 80
```

Apply it and read its status:

```sh
kubectl apply -f fleet-route.yaml
kubectl -n starfleet-168-010-02-01 get httproute fleet -o jsonpath='{range .status.parents[0].conditions[*]}{.type}={.status}{"\n"}{end}'
```

Both `Accepted=True` and `ResolvedRefs=True` print.

## Step 3: test both paths

```sh
kubectl -n starfleet-168-010-02-01 exec probe -- curl -s http://$edge.envoy-gateway-system/bridge/
kubectl -n starfleet-168-010-02-01 exec probe -- curl -s http://$edge.envoy-gateway-system/scout/
```

The first request prints `bridge-ok`, the second `scout-ok`. The proxy may need a few seconds after the apply before it routes.

## Check your work

```sh
astrona submit
```

Every check passes.
