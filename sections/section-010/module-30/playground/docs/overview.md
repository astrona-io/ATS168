# Playground Guide: ConfigMaps And Secrets

This playground is a kind cluster with one control plane node and one worker node. The namespace `starfleet` runs the Deployment `shuttle`: one busybox container that sleeps, with the variable `MODE=cruise` set directly in its manifest. You create every ConfigMap and Secret yourself while you read the module.

## Connect to the playground

The terminal of the browser workspace is already connected. To work from a shell on your own computer instead, select the playground's kubeconfig and check the context:

```sh
export KUBECONFIG="$(astrona kubeconfig ats-168-playground-010-03)"
test "$(kubectl config current-context)" = "kind-astro-ats-168-playground-010-03" || exit 1
```

## Move a setting into a ConfigMap

```sh
kubectl -n starfleet exec deploy/shuttle -- printenv MODE
kubectl -n starfleet create configmap shuttle-config --from-literal=MODE=warp --from-literal=SPEED=9
kubectl -n starfleet edit deployment shuttle
kubectl -n starfleet exec deploy/shuttle -- printenv MODE
```

In the editor, replace `value: cruise` with a `valueFrom.configMapKeyRef`, or replace the whole `env` list with `envFrom`.

## Store a token in a Secret

```sh
kubectl -n starfleet create secret generic shuttle-token --from-literal=token=T0k3n-4815
kubectl -n starfleet get secret shuttle-token -o yaml
kubectl -n starfleet get secret shuttle-token -o jsonpath='{.data.token}' | base64 -d
```

## Mount both as files

Add `volumes` and `volumeMounts` for `shuttle-config` and `shuttle-token` to the Deployment, then:

```sh
kubectl -n starfleet exec deploy/shuttle -- ls /etc/shuttle/config /etc/shuttle/secret
kubectl -n starfleet patch configmap shuttle-config --type merge -p '{"data":{"MODE":"impulse"}}'
kubectl -n starfleet exec deploy/shuttle -- cat /etc/shuttle/config/MODE
kubectl -n starfleet exec deploy/shuttle -- printenv MODE
```

## Clean up

```sh
kubectl -n starfleet delete configmap shuttle-config
kubectl -n starfleet delete secret shuttle-token
```

The summary page of the module removes the playground.
