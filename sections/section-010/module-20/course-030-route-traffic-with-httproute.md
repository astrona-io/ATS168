# Route Traffic With HTTPRoute

The Gateway `edge` accepts HTTP on port 80, but answers every request with `404`. An HTTPRoute tells it where requests go. In this part you write one route with two rules: `/bridge` goes to the Service `bridge`, `/scout` to the Service `scout`.

## Write the route

Write `fleet-route.yaml` in `nano`:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: fleet
  namespace: starfleet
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

- `parentRefs` attaches the route to the Gateway `edge`. Without a namespace, it means the namespace of the route.
- Each entry in `rules` has `matches`, the requests it takes, and `backendRefs`, where they go. A `backendRef` names a Service and its port, the Service `port`, not the container port.
- `PathPrefix` `/bridge` matches `/bridge`, `/bridge/` and `/bridge/anything`. `Exact` would match only `/bridge`.

![Diagram: the probe pod sends requests to the Envoy proxy Service of the Gateway edge. The HTTPRoute fleet sends /bridge to the Service bridge and /scout to the Service scout; any other path gets 404](images/httproute-paths.svg)

## Apply and test it

```sh
kubectl apply -f fleet-route.yaml
kubectl -n starfleet get httproute
```

```text
NAME    HOSTNAMES   AGE
fleet               5s
```

`HOSTNAMES` is empty, so the route matches requests for any host name. Send requests through the proxy, with the `edge` variable from the previous part:

```sh
kubectl -n starfleet exec probe -- curl -s http://$edge.envoy-gateway-system/bridge/
kubectl -n starfleet exec probe -- curl -s http://$edge.envoy-gateway-system/scout/
kubectl -n starfleet exec probe -- curl -s -o /dev/null -w '%{http_code}\n' http://$edge.envoy-gateway-system/
```

```text
bridge-ok
scout-ok
404
```

Each path reaches its own Service; the root path `/` matches no rule and still gets `404`. Without the final slash, nginx in the `bridge` pod answers `/bridge` with a redirect to `/bridge/`:

```sh
kubectl -n starfleet exec probe -- curl -s -i http://$edge.envoy-gateway-system/bridge
```

```text
HTTP/1.1 301 Moved Permanently
server: nginx/1.30.8
date: Tue, 01 Dec 2026 12:16:42 GMT
content-type: text/html
content-length: 169
location: http://envoy-starfleet-edge-4885060e.envoy-gateway-system/bridge/

<html>
<head><title>301 Moved Permanently</title></head>
<body>
<center><h1>301 Moved Permanently</h1></center>
<hr><center>nginx/1.30.8</center>
</body>
</html>
```

The `server: nginx/1.30.8` header shows that the redirect came from the application, not from the gateway: the route worked, and the application decided. The route passes the path on unchanged. A filter in the rule, such as `URLRewrite`, could change it, but this course does not need one.

## Read the status of a route

The controller writes what it thinks of each route into its status, once per parent Gateway:

```sh
kubectl -n starfleet describe httproute fleet
```

```text
...
Status:
  Parents:
    Conditions:
      Last Transition Time:  2026-12-01T12:16:36Z
      Message:               Route is accepted
      Observed Generation:   1
      Reason:                Accepted
      Status:                True
      Type:                  Accepted
      Last Transition Time:  2026-12-01T12:16:36Z
      Message:               Resolved all the Object references for the Route
      Observed Generation:   1
      Reason:                ResolvedRefs
      Status:                True
      Type:                  ResolvedRefs
    Controller Name:         gateway.envoyproxy.io/gatewayclass-controller
    Parent Ref:
      Group:  gateway.networking.k8s.io
      Kind:   Gateway
      Name:   edge
Events:       <none>
```

- `Accepted True`: the Gateway took the route.
- `ResolvedRefs True`: every Service in `backendRefs` exists.

The Gateway counts the routes attached to each listener:

```sh
kubectl -n starfleet get gateway edge -o jsonpath='{.status.listeners[0].name} attachedRoutes={.status.listeners[0].attachedRoutes}{"\n"}'
```

```text
http attachedRoutes=1
```

## When a backend is wrong

A typo in a Service name does not stop the apply. Change the second `backendRef` to `scuot`, apply, and read the conditions:

```sh
kubectl -n starfleet get httproute fleet -o jsonpath='{range .status.parents[0].conditions[*]}{.type}={.status} {.reason}{"\n"}{end}'
kubectl -n starfleet exec probe -- curl -s -o /dev/null -w '%{http_code}\n' http://$edge.envoy-gateway-system/scout/
```

```text
Accepted=True Accepted
ResolvedRefs=False BackendNotFound
500
```

The route is still accepted, and `/bridge/` still works, but `ResolvedRefs` is `False` with the reason `BackendNotFound`, and `/scout/` gets `500`. Fix the name back to `scout` and apply again. When a route does not work, read these two conditions first.

## More than paths

The same rule shape can match on more than a path. `hostnames: ["fleet.example.com"]` on the route limits it to one host; `matches` can test headers, query parameters and the method; and a rule with two `backendRefs` and a `weight` on each splits traffic, for example 90 to 10 between two versions of an application. HTTPS needs a listener with `protocol: HTTPS` and a certificate Secret. You do not need these for the lab, but they are why teams move from Ingress annotations to the Gateway API.

## Common pitfalls

> [!WARNING]
> - `parentRefs` must name the Gateway; a route without a parent is never used.
> - `backendRefs.port` is the Service port, not the container port.
> - A route can be `Accepted` and still broken. Check `ResolvedRefs` too.
> - A `404` from the gateway (no `server: nginx` header) means no rule matched. A `404` or `301` from the application means the route worked.
