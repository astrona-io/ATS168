# PersistentVolumes, Claims And StorageClasses

Storage that outlives a pod lives outside the pod: on a disk in the cloud, on a network file server, or on a node's disk. Kubernetes splits the job into three objects, so an application can ask for storage without knowing where it comes from.

## Three objects

- A **PersistentVolume (PV)** is one piece of real storage: a cloud disk, a network share, a folder on a node. It is a cluster-wide object, not in a namespace.
- A **PersistentVolumeClaim (PVC)** is a request for storage in one namespace: how much, how it is accessed, and from which class. A pod mounts the claim, never the volume directly.
- A **StorageClass** describes a kind of storage and names the **provisioner** that creates volumes of that kind.

When a claim appears, a matching volume is bound to it, one to one. With a StorageClass, the provisioner creates that volume on demand. This is **dynamic provisioning**, and it is how almost every cluster works today. The older way, an administrator creating PersistentVolumes by hand for claims to pick, still exists.

![Diagram: a pod uses the PVC logbook, which asks for 1Gi ReadWriteOnce. The StorageClass standard names the provisioner rancher.io/local-path, which creates a PersistentVolume that binds to the claim. The volume is a folder on the worker node disk](images/pvc-pv-storageclass.svg)

The split matches two roles. The cluster administrator decides which storage exists and configures classes. The application team writes claims, and the same claim works on any cluster that has a class with that name.

## The StorageClass of your cluster

```sh
kubectl get storageclass
kubectl get pv
```

```text
NAME                 PROVISIONER             RECLAIMPOLICY   VOLUMEBINDINGMODE      ALLOWVOLUMEEXPANSION   AGE
standard (default)   rancher.io/local-path   Delete          WaitForFirstConsumer   false                  26m
No resources found
```

kind installs one class, `standard`, marked `(default)`: a claim without `storageClassName` uses it. Its columns are the important settings of any class:

- **PROVISIONER** `rancher.io/local-path` creates each volume as a folder on a node's disk. A cloud cluster has a provisioner for the cloud's disks instead.
- **RECLAIMPOLICY** `Delete`: when the claim is deleted, the volume and its data are deleted too. `Retain` keeps the volume for an administrator to clean up by hand.
- **VOLUMEBINDINGMODE** `WaitForFirstConsumer`: the volume is not created until a pod uses the claim. `Immediate` creates it at once.
- **ALLOWVOLUMEEXPANSION**: whether a claim may later ask for more space.

No PersistentVolume exists yet: dynamic provisioning creates them only for claims.

## Write a claim

```yaml
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: logbook
  namespace: starfleet
spec:
  accessModes:
  - ReadWriteOnce
  storageClassName: standard
  resources:
    requests:
      storage: 1Gi
```

`requests.storage` is the minimum size. `1Gi` is one gibibyte, 1024³ bytes; the same suffixes as for memory apply. `accessModes` says how the volume may be mounted:

| Access mode | Short | Meaning |
|---|---|---|
| `ReadWriteOnce` | RWO | read and write from one node at a time; several pods on that node may share it |
| `ReadOnlyMany` | ROX | read-only from many nodes |
| `ReadWriteMany` | RWX | read and write from many nodes, for example a network file system |
| `ReadWriteOncePod` | RWOP | read and write from exactly one pod |

A claim only binds to a volume that supports the requested mode. Most block storage, such as a cloud disk or `local-path`, offers only `ReadWriteOnce`.

## A claim waits for its first pod

Apply the claim and look at it:

```sh
kubectl apply -f logbook-pvc.yaml
kubectl -n starfleet get pvc
kubectl -n starfleet describe pvc logbook
```

```text
persistentvolumeclaim/logbook created
NAME      STATUS    VOLUME   CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
logbook   Pending                                      standard       <unset>                 0s
```

```text
Events:
  Type    Reason                Age   From                         Message
  ----    ------                ----  ----                         -------
  Normal  WaitForFirstConsumer  0s    persistentvolume-controller  waiting for first consumer to be created before binding
```

`Pending` is correct here, not an error. With `WaitForFirstConsumer`, the volume is created only after the scheduler has picked a node for the first pod. A folder on a node's disk can only be used on that node, so creating it before the pod has a node could put the data in the wrong place.

![Diagram: timeline. The claim is created and stays Pending. A pod that uses the claim is created, and the scheduler picks a node. The volume is provisioned on that node, the claim becomes Bound, and the pod starts](images/wait-for-first-consumer.svg)

The next part gives the claim its first pod.

## Common pitfalls

> [!WARNING]
> - A claim in `Pending` with the event `WaitForFirstConsumer` is waiting for a pod, not broken.
> - A claim in `Pending` with an event such as `storageclass.storage.k8s.io "fast" not found` names a class that does not exist. Check `kubectl get storageclass`.
> - The reclaim policy `Delete` deletes the data with the claim. Use a class with `Retain`, or a backup, for data you cannot lose.
> - `ReadWriteOnce` limits a volume to one node, not to one pod.
