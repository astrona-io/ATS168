# Playground Guide: Volumes And Persistent Storage

This playground is a kind cluster with one control plane node and one worker node. kind installs the StorageClass `standard`, which creates volumes as folders on the node's disk. The namespace `starfleet` runs the Deployment `logbook`: one busybox container named `app` that waits. It has no volume yet; you add an `emptyDir` and a claim while you read the module.

## Connect to the playground

The terminal of the browser workspace is already connected. To work from a shell on your own computer instead, select the playground's kubeconfig and check the context:

```sh
export KUBECONFIG="$(astrona kubeconfig ats-168-playground-010-04)"
test "$(kubectl config current-context)" = "kind-astro-ats-168-playground-010-04" || exit 1
```

## Lose a file

```sh
kubectl -n starfleet exec deploy/logbook -- sh -c 'echo stardate 4815 > /captain.log'
kubectl -n starfleet delete pod -l app=logbook
kubectl -n starfleet exec deploy/logbook -- cat /captain.log
```

## Look at the storage of the cluster

```sh
kubectl get storageclass
kubectl get pv
kubectl -n starfleet get pvc
```

## Keep a file with a claim

Create the claim `logbook` from the module, replace the volume of the Deployment with `persistentVolumeClaim.claimName: logbook`, then:

```sh
kubectl -n starfleet exec deploy/logbook -- sh -c 'echo stardate 4815 >> /data/captain.log'
kubectl -n starfleet delete pod -l app=logbook
kubectl -n starfleet exec deploy/logbook -- cat /data/captain.log
```

## Clean up

```sh
kubectl -n starfleet delete deployment logbook
kubectl -n starfleet delete pvc logbook
```

The summary page of the module removes the playground.
