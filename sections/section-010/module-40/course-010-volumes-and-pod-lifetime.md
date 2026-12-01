# Volumes And Pod Lifetime

The container of `logbook` has a filesystem from its image, and it can write to it. Write a file and read it back:

```sh
kubectl -n starfleet exec deploy/logbook -- sh -c 'echo stardate 4815 > /captain.log'
kubectl -n starfleet exec deploy/logbook -- cat /captain.log
```

```text
stardate 4815
```

## The container filesystem dies with the container

Delete the pod. The Deployment starts a replacement at once:

```sh
kubectl -n starfleet delete pod -l app=logbook
kubectl -n starfleet exec deploy/logbook -- cat /captain.log
```

```text
pod "logbook-64b5d99984-4lks6" deleted from starfleet namespace
cat: can't open '/captain.log': No such file or directory
command terminated with exit code 1
```

The new pod has a new container, started fresh from the image. The written layer of the old container was thrown away with it. This is the same as `docker rm` followed by `docker run`, which [Docker Fundamentals: Keeping Data](https://github.com/astrona-io/ATS139) shows. The same happens without deleting anything when a container crashes: the kubelet restarts it from the image.

## A volume belongs to the pod

A volume is a folder that Kubernetes prepares for a pod and mounts into its containers. Two parts make it, as you saw for ConfigMaps: `volumes` in the pod spec and `volumeMounts` in the container. The simplest kind is `emptyDir`, an empty folder created when the pod starts:

```yaml
    spec:
      terminationGracePeriodSeconds: 2
      containers:
      - name: app
        image: docker.io/library/busybox:1.37.0
        command: ["sh", "-c", "trap 'exit 0' TERM; while true; do sleep 1; done"]
        volumeMounts:
        - name: data
          mountPath: /data
      volumes:
      - name: data
        emptyDir: {}
```

Apply the change with `kubectl -n starfleet edit deployment logbook`, write the log into the volume, and make the container exit. The command of `logbook` ends when it receives the TERM signal, so `kill 1` stops it:

```sh
kubectl -n starfleet exec deploy/logbook -- sh -c 'echo stardate 4815 > /data/captain.log'
kubectl -n starfleet exec deploy/logbook -- kill 1
kubectl -n starfleet get pods
kubectl -n starfleet exec deploy/logbook -- cat /data/captain.log
```

```text
NAME                       READY   STATUS    RESTARTS     AGE
logbook-68bdbd6ff9-r8s28   1/1     Running   1 (4s ago)   7s
stardate 4815
```

`RESTARTS 1`: the kubelet restarted the container inside the same pod, and the file is still there. The `emptyDir` belongs to the pod, not to the container. Now delete the pod:

```sh
kubectl -n starfleet delete pod -l app=logbook
kubectl -n starfleet exec deploy/logbook -- ls /data
```

```text
pod "logbook-68bdbd6ff9-r8s28" deleted from starfleet namespace
```

`ls` prints nothing: the replacement pod got a new, empty folder. An `emptyDir` lives exactly as long as its pod.

![Diagram: three bars. The container filesystem is lost at a container restart. An emptyDir volume survives a container restart and is lost when the pod is deleted. A PersistentVolumeClaim survives pod deletion and is lost only when the claim is deleted](images/storage-lifetimes.svg)

`emptyDir` is still useful: as scratch space, as a cache, or to share files between two containers of one pod. For data that must outlive the pod, the volume has to live outside the pod, which the next part covers.

## Volume types you will meet

A pod can mount many kinds of volume. The ones in this course:

| Volume | Content comes from | Lives as long as |
|---|---|---|
| `emptyDir` | an empty folder on the node | the pod |
| `configMap`, `secret` | a ConfigMap or Secret | the pod; the object lives on |
| `persistentVolumeClaim` | a PersistentVolume | the claim |
| `hostPath` | a folder on the node itself | the node; avoid it for applications |

## Common pitfalls

> [!WARNING]
> - Data written outside a volume is lost on every container restart, not only when the pod is deleted.
> - An `emptyDir` is lost when the pod is deleted, rescheduled or evicted. Do not keep anything there you cannot rebuild.
> - A `mountPath` hides whatever the image had at that path.
> - `hostPath` ties a pod to one node and gives it access to the node's files. Use a claim instead.
