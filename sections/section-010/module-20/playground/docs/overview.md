# Playground Guide: Ingress And The Gateway API

This playground is a kind cluster with one control plane node and one worker node. Envoy Gateway runs in `envoy-gateway-system`, and the GatewayClass `eg` points at it. The namespace `starfleet` runs `bridge` and `scout`, each a Deployment with a ClusterIP Service on port 80, and the pod `probe` with `curl`. You create the Gateway and the routes yourself while you read the module.

## Connect to the playground

The terminal of the browser workspace is already connected. To work from a shell on your own computer instead, select the playground's kubeconfig and check the context:

```sh
export KUBECONFIG="$(astrona kubeconfig ats-168-playground-010-02)"
test "$(kubectl config current-context)" = "kind-astro-ats-168-playground-010-02" || exit 1
```

## An Ingress without a controller

```sh
kubectl apply -f fleet-ingress.yaml
kubectl -n starfleet get ingress
kubectl get ingressclass
kubectl -n starfleet delete ingress fleet
```

## Create the Gateway

```sh
kubectl get gatewayclass
kubectl apply -f edge-gateway.yaml
kubectl -n starfleet wait --for=condition=Programmed gateway/edge
edge=$(kubectl -n envoy-gateway-system get service -l gateway.envoyproxy.io/owning-gateway-name=edge,gateway.envoyproxy.io/owning-gateway-namespace=starfleet -o jsonpath='{.items[0].metadata.name}')
kubectl -n starfleet exec probe -- curl -s -i http://$edge.envoy-gateway-system/bridge/
```

## Add the routes

```sh
kubectl apply -f fleet-route.yaml
kubectl -n starfleet exec probe -- curl -s http://$edge.envoy-gateway-system/bridge/
kubectl -n starfleet exec probe -- curl -s http://$edge.envoy-gateway-system/scout/
kubectl -n starfleet describe httproute fleet
```

## Clean up

```sh
kubectl -n starfleet delete httproute fleet
kubectl -n starfleet delete gateway edge
```

The summary page of the module removes the playground.
