# The Gateway API

The Gateway API is a set of Kubernetes APIs for routing traffic into and inside a cluster. Like Ingress, it is implemented by a controller that programs a proxy. Unlike Ingress, it is split into several objects, each owned by a different role, and its common features are part of the spec instead of annotations. Many projects implement it, among them Envoy Gateway, Istio, Cilium, NGINX Gateway Fabric and Traefik.

## The objects and the roles

![Diagram: three layers. The infrastructure provider owns the GatewayClass eg, which names the Envoy Gateway controller. The cluster operator owns the Gateway edge, which listens for HTTP on port 80. Application developers own HTTPRoutes, which attach to edge and point at the Services bridge and scout](images/gateway-roles.svg)

- **GatewayClass**: a kind of gateway, and which controller runs it. It is cluster-scoped, like a StorageClass. The infrastructure provider, the team or cloud that installs the controller, creates it.
- **Gateway**: one entry point with its listeners: protocol, port, and optionally host names and certificates. The cluster operator creates it.
- **HTTPRoute**: the routing rules for HTTP, attached to a Gateway: which host, path or header goes to which Service. Application teams own their own routes, in their own namespaces.

The split lets each role change its own part. An application team can add a path without touching the Gateway, and the operator can move the Gateway to another load balancer without touching any route. Other route kinds exist for other protocols, such as GRPCRoute, TLSRoute and TCPRoute.

The objects are custom resources. Envoy Gateway installed them in the playground:

```sh
kubectl api-resources --api-group=gateway.networking.k8s.io
```

```text
NAME                 SHORTNAMES   APIVERSION                     NAMESPACED   KIND
backendtlspolicies   btlspolicy   gateway.networking.k8s.io/v1   true         BackendTLSPolicy
gatewayclasses       gc           gateway.networking.k8s.io/v1   false        GatewayClass
gateways             gtw          gateway.networking.k8s.io/v1   true         Gateway
grpcroutes                        gateway.networking.k8s.io/v1   true         GRPCRoute
httproutes                        gateway.networking.k8s.io/v1   true         HTTPRoute
listenersets         lset         gateway.networking.k8s.io/v1   true         ListenerSet
referencegrants      refgrant     gateway.networking.k8s.io/v1   true         ReferenceGrant
tcproutes                         gateway.networking.k8s.io/v1   true         TCPRoute
tlsroutes                         gateway.networking.k8s.io/v1   true         TLSRoute
udproutes                         gateway.networking.k8s.io/v1   true         UDPRoute
```

## The controller and the GatewayClass

The controller of Envoy Gateway runs as one Deployment:

```sh
kubectl -n envoy-gateway-system get pods
kubectl get gatewayclass
```

```text
NAME                             READY   STATUS      RESTARTS   AGE
eg-gateway-helm-certgen-pwvpj    0/1     Completed   0          31s
envoy-gateway-6864d58c75-4tlvq   1/1     Running     0          20s
```

```text
NAME   CONTROLLER                                      ACCEPTED   AGE
eg     gateway.envoyproxy.io/gatewayclass-controller   True       1s
```

The `certgen` pod is a one-time Job of the install that created certificates. `ACCEPTED True` means the controller named in the GatewayClass has taken it on.

## Create a Gateway

Write `edge-gateway.yaml` in `nano`:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: edge
  namespace: starfleet
spec:
  gatewayClassName: eg
  listeners:
  - name: http
    protocol: HTTP
    port: 80
```

`gatewayClassName` picks the controller. The one listener accepts plain HTTP on port 80 for any host name. Apply it and wait until it is programmed:

```sh
kubectl apply -f edge-gateway.yaml
kubectl -n starfleet wait --for=condition=Programmed gateway/edge
kubectl -n starfleet get gateway edge
```

```text
gateway.gateway.networking.k8s.io/edge condition met
NAME   CLASS   ADDRESS         PROGRAMMED   AGE
edge   eg      10.96.181.200   True         12s
```

For each Gateway, Envoy Gateway starts an Envoy proxy as a Deployment with a Service, in its own namespace:

```sh
kubectl -n envoy-gateway-system get pods,services -l gateway.envoyproxy.io/owning-gateway-name=edge
```

```text
NAME                                                 READY   STATUS    RESTARTS   AGE
pod/envoy-starfleet-edge-4885060e-78f5b9d7b8-vsmmp   2/2     Running   0          11s

NAME                                    TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)   AGE
service/envoy-starfleet-edge-4885060e   ClusterIP   10.96.181.200   <none>        80/TCP    12s
```

The Gateway's `ADDRESS` is the address of that Service. On a cloud, the proxy Service would be a LoadBalancer Service with a public address. In the playground it is a ClusterIP Service, set in the GatewayClass parameters, because kind has no load balancers; you send requests from the `probe` pod instead. The name has a hash at the end, so save it in a variable:

```sh
edge=$(kubectl -n envoy-gateway-system get service -l gateway.envoyproxy.io/owning-gateway-name=edge,gateway.envoyproxy.io/owning-gateway-namespace=starfleet -o jsonpath='{.items[0].metadata.name}')
kubectl -n starfleet exec probe -- curl -s -i http://$edge.envoy-gateway-system/bridge/
```

```text
HTTP/1.1 404 Not Found
date: Tue, 01 Dec 2026 12:16:36 GMT
content-length: 0

```

The proxy answers, but it has no route, so every request gets `404 Not Found`. The next part adds the routes.

## Common pitfalls

> [!WARNING]
> - The GatewayClass is cluster-scoped; the Gateway and the routes are namespaced.
> - A Gateway whose `gatewayClassName` names no existing class stays without an address and never becomes `Programmed`.
> - The Gateway API objects are custom resources. Without an implementation installed, `kubectl apply` of a Gateway fails with `no matches for kind "Gateway"`.
