# ConfigMaps

The Deployment `shuttle` in your playground sets its mode directly in the manifest:

```yaml
        env:
        - name: MODE
          value: cruise
```

That works, but the value is now part of the Deployment. A test cluster and a production cluster need different values, so they would need different Deployment manifests, and anyone who changes a setting edits the workload itself. A ConfigMap moves settings into an object of their own.

## Why configuration lives outside the image

Build one image and run it everywhere. The image holds the program; the cluster gives it the settings for the place where it runs. Each namespace or cluster gets its own ConfigMap with the same name and different values, and the Deployment stays identical.

![Diagram: one image busybox:1.37.0 runs in two namespaces. In testing, the ConfigMap holds MODE=cruise and the container sees MODE=cruise. In production, the ConfigMap holds MODE=warp and the container sees MODE=warp](images/config-outside-image.svg)

This is the same idea as `docker run -e MODE=warp`, from [Docker Fundamentals: Running Containers](https://github.com/astrona-io/ATS138), with the values kept in the cluster instead of on the command line.

## Look at the starting point

```sh
kubectl -n starfleet get deployment,pods
kubectl -n starfleet exec deploy/shuttle -- printenv MODE
```

```text
NAME                      READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/shuttle   1/1     1            1           4s

NAME                           READY   STATUS    RESTARTS   AGE
pod/shuttle-865bdcdd68-77gg5   1/1     Running   0          4s
cruise
```

`kubectl exec deploy/shuttle` runs the command in one pod of the Deployment, so you do not need the pod name. `printenv MODE` prints one variable, as on any Linux machine.

## Create a ConfigMap

A ConfigMap holds keys and string values. Create one with two keys:

```sh
kubectl -n starfleet create configmap shuttle-config --from-literal=MODE=warp --from-literal=SPEED=9
kubectl -n starfleet get configmap shuttle-config -o yaml
```

```text
configmap/shuttle-config created
apiVersion: v1
data:
  MODE: warp
  SPEED: "9"
kind: ConfigMap
metadata:
  creationTimestamp: "2026-12-01T12:23:57Z"
  name: shuttle-config
  namespace: starfleet
  resourceVersion: "3161"
  uid: ce769fb5-630d-4d0f-916a-ef401fc40fde
```

The values sit under `data`. Every value is a string, so YAML needs quotes around `"9"`; written as a manifest, `SPEED: 9` would be rejected because a number is not a string. `--from-file=<file>` creates a key from a file instead, with the file name as the key and the content as the value. A ConfigMap holds at most 1 MiB.

`kubectl get configmaps` also shows `kube-root-ca.crt`. Kubernetes puts that ConfigMap into every namespace; it holds the certificate pods use to trust the API server.

```text
NAME               DATA   AGE
kube-root-ca.crt   1      16s
shuttle-config     2      12s
```

## One key as one variable: `env`

Replace the fixed value in the Deployment with a reference to the ConfigMap. Open the manifest with `kubectl -n starfleet edit deployment shuttle`, or change your own copy and apply it. The container section becomes:

```yaml
      containers:
      - name: app
        image: docker.io/library/busybox:1.37.0
        command: ["sh", "-c", "while true; do sleep 3600; done"]
        env:
        - name: MODE
          valueFrom:
            configMapKeyRef:
              name: shuttle-config
              key: MODE
```

`name` under `env` is the variable inside the container; `configMapKeyRef` says which ConfigMap and which key fill it. The two names may differ. Changing the pod template starts a new pod:

```sh
kubectl -n starfleet rollout status deployment/shuttle
kubectl -n starfleet exec deploy/shuttle -- printenv MODE
kubectl -n starfleet exec deploy/shuttle -- printenv SPEED
```

```text
warp
command terminated with exit code 1
```

`MODE` now comes from the ConfigMap. `SPEED` is not set: `env` takes only the keys you list.

## Every key at once: `envFrom`

When a ConfigMap holds exactly the variables an application wants, `envFrom` imports all keys, each as a variable of the same name:

```yaml
        envFrom:
        - configMapRef:
            name: shuttle-config
```

```sh
kubectl -n starfleet exec deploy/shuttle -- sh -c 'env | grep -E "^(MODE|SPEED)="'
```

```text
MODE=warp
SPEED=9
```

`envFrom` is shorter, but the manifest no longer shows which variables the container gets. When both `env` and `envFrom` set the same variable, `env` wins.

## A change does not reach a running container

Change the ConfigMap and read the variable again, even a minute later:

```sh
kubectl -n starfleet patch configmap shuttle-config --type merge -p '{"data":{"MODE":"impulse"}}'
kubectl -n starfleet exec deploy/shuttle -- printenv MODE
```

```text
configmap/shuttle-config patched
warp
```

The kubelet copies environment variables into the container once, when it starts. A running process never sees a new value. Start new pods to pick up the change:

```sh
kubectl -n starfleet rollout restart deployment/shuttle
kubectl -n starfleet rollout status deployment/shuttle
kubectl -n starfleet exec deploy/shuttle -- printenv MODE
```

```text
deployment.apps/shuttle restarted
Waiting for deployment "shuttle" rollout to finish: 1 old replicas are pending termination...
deployment "shuttle" successfully rolled out
impulse
```

`rollout restart` changes an annotation in the pod template, so the Deployment rolls out new pods with the same spec. Files from a ConfigMap behave differently; the part Mount Configuration As Files shows how.

## A missing ConfigMap stops the container

A pod that refers to a ConfigMap that does not exist cannot start. Here `envFrom` names `shuttle-cfg`, a typo:

```text
NAME   READY   STATUS                       RESTARTS   AGE
typo   0/1     CreateContainerConfigError   0          8s
```

`kubectl describe pod typo` names the problem in its events:

```text
  Warning  Failed     7s (x2 over 8s)  kubelet            spec.containers{typo}: Error: configmap "shuttle-cfg" not found
```

Create the ConfigMap, or fix the name, and the kubelet starts the container on its next try. Add `optional: true` to the reference only when the application really can run without it.

## Common pitfalls

> [!WARNING]
> - Values are strings. Quote numbers and booleans in a ConfigMap manifest: `SPEED: "9"`, `DEBUG: "true"`.
> - A ConfigMap belongs to one namespace. A pod can only refer to a ConfigMap in its own namespace.
> - Changing a ConfigMap does not change the environment of running containers. Restart the pods with `kubectl rollout restart`.
> - `CreateContainerConfigError` almost always means a missing ConfigMap, Secret or key. Read the events with `kubectl describe pod`.
