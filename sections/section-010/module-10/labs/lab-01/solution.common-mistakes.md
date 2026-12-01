---
title: Common Mistakes
order: 2
summary: The mistakes that keep a check red in this lab, and how to fix each one.
---

# Common Mistakes

Each mistake below keeps one check red. The fix is always one or two commands.

## The EndpointSlice is empty

The selector does not match the pod labels. `kubectl create service clusterip scout` sets the selector `app: scout`, which matches, but a typo in a manifest does not. Compare `kubectl -n starfleet-168-010-01-01 get service scout -o jsonpath='{.spec.selector}'` with `kubectl -n starfleet-168-010-01-01 get pods --show-labels`, fix the manifest and apply it again.

## `scout-service` says the Service must listen on port 80

`kubectl expose deployment scout --port=8080` creates a Service on port 8080. The task asks for port 80. Delete the Service and create it again with `--port=80`, or fix `port` in the manifest.

## `bridge-upstream` refuses the value

The value must name the Service `scout`, with or without the namespace and `.svc.cluster.local`, and may start with `http://`. An address such as `10.96.0.42`, a pod name or the name `scout-nodeport` is refused. Recreate the ConfigMap:

```sh
kubectl -n starfleet-168-010-01-01 delete configmap bridge-config
kubectl -n starfleet-168-010-01-01 create configmap bridge-config --from-literal=upstream=http://scout.starfleet-168-010-01-01.svc.cluster.local
```

## `scout-nodeport` is rejected or uses another port

Without `nodePort: 30080`, Kubernetes picks a random port. `kubectl create service nodeport scout-nodeport --tcp=80:80 --node-port=30080` sets the port, but it selects `app: scout-nodeport`, so you must change the selector to `app: scout` with `kubectl edit` or use the manifest from the solution.
