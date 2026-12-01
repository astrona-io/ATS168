# Playground Guide: Services And DNS

This playground is a kind cluster with one control plane node and one worker node. The namespace `starfleet` runs the Deployment `scout` (two nginx pods, label `app: scout`) and the pod `probe`, which has `curl` and `nslookup`. You create every Service yourself while you read the module.

## Connect to the playground

The terminal of the browser workspace is already connected. To work from a shell on your own computer instead, select the playground's kubeconfig and check the context:

```sh
export KUBECONFIG="$(astrona kubeconfig ats-168-playground-010-01)"
test "$(kubectl config current-context)" = "kind-astro-ats-168-playground-010-01" || exit 1
```

## Pod addresses change

```sh
kubectl -n starfleet get pods -o wide
kubectl -n starfleet delete pod <one-scout-pod>
kubectl -n starfleet get pods -l app=scout -o wide
```

## Create a ClusterIP Service

Write `scout-service.yaml` with a Service `scout` that selects `app: scout` on port 80, then:

```sh
kubectl apply -f scout-service.yaml
kubectl -n starfleet get service scout
kubectl -n starfleet get endpointslices -l kubernetes.io/service-name=scout
kubectl -n starfleet exec probe -- curl -s http://scout
```

## Open a NodePort

Write `scout-nodeport.yaml` with `type: NodePort` and `nodePort: 30080`, then request it on a node address:

```sh
kubectl apply -f scout-nodeport.yaml
kubectl get nodes -o wide
kubectl -n starfleet exec probe -- curl -s -o /dev/null -w '%{http_code}\n' http://<node-ip>:30080
```

## Look up names

```sh
kubectl -n starfleet exec probe -- cat /etc/resolv.conf
kubectl -n starfleet exec probe -- nslookup scout.starfleet.svc.cluster.local
kubectl create namespace harbor
kubectl -n harbor run caller --image=docker.io/curlimages/curl:8.22.0 --command -- sleep infinity
kubectl -n harbor exec caller -- curl -s http://scout.starfleet
```

## Clean up

```sh
kubectl delete namespace harbor
kubectl -n starfleet delete service scout scout-nodeport
```

The summary page of the module removes the playground.
