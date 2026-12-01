# Configure An App From A ConfigMap And A Secret — Solution

You solve this lab with `kubectl create`, `nano` and `kubectl apply`. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check passes as you finish its task.

## Step 1: look at the starting state

```sh
kubectl -n starfleet-168-010-03-01 get deployment shuttle -o jsonpath='{.spec.template.spec.containers[0].env}'; echo
kubectl -n starfleet-168-010-03-01 exec deploy/shuttle -- printenv MODE TOKEN
```

Both values are written into the Deployment, and both are in the environment of the container.

## Step 2: create the ConfigMap and the Secret

```sh
kubectl -n starfleet-168-010-03-01 create configmap shuttle-config --from-literal=MODE=warp
kubectl -n starfleet-168-010-03-01 create secret generic shuttle-token --from-literal=token=T0k3n-4815
```

Nothing changes in the container yet: the Deployment does not use either object.

## Step 3: change the Deployment (checks `config-map`, `secret-mounted` and `token-not-in-env`)

Save the manifest and open it in `nano`:

```sh
kubectl -n starfleet-168-010-03-01 get deployment shuttle -o yaml > shuttle.yaml
nano shuttle.yaml
```

Replace the `env` list of the container `app`, and add the volume. The container and the pod spec end up like this:

```yaml
    spec:
      terminationGracePeriodSeconds: 2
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
        volumeMounts:
        - name: token
          mountPath: /etc/shuttle
          readOnly: true
      volumes:
      - name: token
        secret:
          secretName: shuttle-token
```

The `TOKEN` entry is gone. Apply the manifest and wait for the new pod:

```sh
kubectl apply -f shuttle.yaml
kubectl -n starfleet-168-010-03-01 rollout status deployment/shuttle
```

## Step 4: test from inside the container

```sh
kubectl -n starfleet-168-010-03-01 exec deploy/shuttle -- printenv MODE
kubectl -n starfleet-168-010-03-01 exec deploy/shuttle -- cat /etc/shuttle/token; echo
kubectl -n starfleet-168-010-03-01 exec deploy/shuttle -- printenv TOKEN
```

The first command prints `warp`, the second `T0k3n-4815`. The third prints nothing and ends with `command terminated with exit code 1`: the variable no longer exists.

## Check your work

```sh
astrona submit
```

Every check passes.
