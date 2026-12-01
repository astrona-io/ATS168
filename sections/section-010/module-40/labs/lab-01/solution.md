# Keep Data Across Pod Restarts With A PVC — Solution

You solve this lab with `nano`, `kubectl apply` and `kubectl exec`. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check passes as you finish its task.

## Step 1: look at the starting state

```sh
kubectl -n starfleet-168-010-04-01 get deployment logbook -o jsonpath='{.spec.template.spec.volumes}'; echo
kubectl -n starfleet-168-010-04-01 exec deploy/logbook -- cat /data/boot.log
kubectl get storageclass
```

The volume is an `emptyDir`, and `boot.log` holds only the name of the current pod.

## Step 2: create the claim

Write `pvc.yaml`:

```yaml
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: logbook
  namespace: starfleet-168-010-04-01
spec:
  accessModes:
  - ReadWriteOnce
  storageClassName: standard
  resources:
    requests:
      storage: 1Gi
```

```sh
kubectl apply -f pvc.yaml
kubectl -n starfleet-168-010-04-01 get pvc logbook
```

The claim stays `Pending`: the class `standard` waits for the first pod that uses it.

## Step 3: mount the claim (checks `claim-bound` and `mounted`)

```sh
kubectl -n starfleet-168-010-04-01 edit deployment logbook
```

Replace the `emptyDir` of the volume `data` with the claim:

```yaml
      volumes:
      - name: data
        persistentVolumeClaim:
          claimName: logbook
```

Leave `volumeMounts` and the command as they are. Wait for the new pod and look at the claim again:

```sh
kubectl -n starfleet-168-010-04-01 rollout status deployment/logbook
kubectl -n starfleet-168-010-04-01 get pvc logbook
```

The claim is now `Bound` to a new PersistentVolume.

## Step 4: write the log and replace the pod (check `log-kept`)

```sh
kubectl -n starfleet-168-010-04-01 exec deploy/logbook -- sh -c 'echo stardate 4815 >> /data/captain.log'
kubectl -n starfleet-168-010-04-01 delete pod -l app=logbook
kubectl -n starfleet-168-010-04-01 rollout status deployment/logbook
kubectl -n starfleet-168-010-04-01 exec deploy/logbook -- cat /data/captain.log /data/boot.log
```

The new pod reads `stardate 4815`, and `boot.log` lists two pod names: the pod you deleted and the current one.

## Check your work

```sh
astrona submit
```

Every check passes.
