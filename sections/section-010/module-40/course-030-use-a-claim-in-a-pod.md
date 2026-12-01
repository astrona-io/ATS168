# Use A Claim In A Pod

The claim `logbook` waits for its first pod. Give it one: replace the `emptyDir` of the Deployment with the claim.

## Mount the claim

Only the volume changes. `volumeMounts` stays as it was:

```yaml
        volumeMounts:
        - name: data
          mountPath: /data
      volumes:
      - name: data
        persistentVolumeClaim:
          claimName: logbook
```

Apply it and watch the claim:

```sh
kubectl -n starfleet edit deployment logbook
kubectl -n starfleet rollout status deployment/logbook
kubectl -n starfleet get pvc
kubectl get pv
```

```text
NAME      STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
logbook   Bound    pvc-9b901f17-c580-45be-846e-ae95542850f8   1Gi        RWO            standard       <unset>                 6s
NAME                                       CAPACITY   ACCESS MODES   RECLAIM POLICY   STATUS   CLAIM               STORAGECLASS   VOLUMEATTRIBUTESCLASS   REASON   AGE
pvc-9b901f17-c580-45be-846e-ae95542850f8   1Gi        RWO            Delete           Bound    starfleet/logbook   standard       <unset>                          3s
```

The scheduler placed the new pod on the worker node, the provisioner created a PersistentVolume for the claim, and the two are `Bound` to each other. The volume's name comes from the claim's ID. Its `CLAIM` column shows the namespace and name of the claim it belongs to.

## Where the data really is

Ask the volume where it lives:

```sh
kubectl get pv -o jsonpath='{.items[0].spec.hostPath.path}{"\n"}{.items[0].spec.nodeAffinity}{"\n"}'
```

```text
/var/local-path-provisioner/pvc-9b901f17-c580-45be-846e-ae95542850f8_starfleet_logbook
{"required":{"nodeSelectorTerms":[{"matchExpressions":[{"key":"kubernetes.io/hostname","operator":"In","values":["astro-ats-168-playground-010-04-worker"]}]}]}}
```

The data is a folder on the worker node, and the `nodeAffinity` pins every pod that uses this volume to that node. A cloud disk would instead be attached to whichever node runs the pod. Inside the container, the mount looks like any folder:

```sh
kubectl -n starfleet exec deploy/logbook -- df -h /data
```

```text
Filesystem                Size      Used Available Use% Mounted on
/dev/vda4                99.4G     51.4G     48.0G  52% /data
```

`df` shows the node's whole disk, not 1Gi. The `local-path` provisioner does not enforce sizes; a cloud provisioner creates a disk of exactly the requested size.

## Data survives the pod

Write the log into the claim, delete the pod, and read the log from the new pod:

```sh
kubectl -n starfleet exec deploy/logbook -- sh -c 'echo stardate 4815 >> /data/captain.log'
kubectl -n starfleet delete pod -l app=logbook
kubectl -n starfleet get pods
kubectl -n starfleet exec deploy/logbook -- cat /data/captain.log
```

```text
NAME                       READY   STATUS    RESTARTS   AGE
logbook-7c976cdd67-zl74q   1/1     Running   0          3s
stardate 4815
```

The pod is new, `RESTARTS 0`, and the log is still there. The claim and its volume do not belong to any pod; the Deployment's new pod mounted the same claim again.

## Deleting the claim

A claim in use is protected. Try to delete it while the pod runs:

```sh
kubectl -n starfleet delete pvc logbook --wait=false
kubectl -n starfleet get pvc
```

```text
persistentvolumeclaim "logbook" deleted from starfleet namespace
NAME      STATUS        VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
logbook   Terminating   pvc-9b901f17-c580-45be-846e-ae95542850f8   1Gi        RWO            standard       <unset>                 35s
```

`kubectl describe pvc logbook` shows why it stays:

```text
Finalizers:    [kubernetes.io/pvc-protection]
...
Used By:       logbook-7c976cdd67-zl74q
```

The finalizer `kubernetes.io/pvc-protection` holds the claim until no pod uses it. Delete the Deployment, and the claim goes. Because the reclaim policy is `Delete`, the volume and the folder on the node go with it:

```sh
kubectl -n starfleet delete deployment logbook
kubectl -n starfleet get pvc
kubectl get pv
```

```text
deployment.apps "logbook" deleted from starfleet namespace
No resources found in starfleet namespace.
No resources found
```

The log is gone for good. With `Retain`, the volume would stay, in status `Released`, until an administrator deals with it.

## One claim per replica: StatefulSets

All pods of a Deployment share its claims. With `ReadWriteOnce`, more replicas only work on the same node, and two copies of a database writing into one folder would corrupt it. A **StatefulSet** solves this: its `volumeClaimTemplates` create one claim per pod, named after the pod, such as `data-db-0` and `data-db-1`. Pod `db-0` gets the claim `data-db-0` back every time it is replaced. Databases and other clustered systems run as StatefulSets for that reason.

## Common pitfalls

> [!WARNING]
> - Two pods on different nodes cannot mount one `ReadWriteOnce` claim. The second pod stays `ContainerCreating` or `Pending`; use one replica or a StatefulSet.
> - A `local-path` volume pins its pods to one node. If that node is gone, the data is gone.
> - Deleting a namespace deletes its claims, and with `Delete` their data.
> - A claim stuck in `Terminating` is still used by a pod. `kubectl describe pvc` lists it under `Used By`.
