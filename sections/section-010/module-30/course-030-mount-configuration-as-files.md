# Mount Configuration As Files

Many programs read their settings from a file, such as `nginx.conf` or a certificate, not from variables. A ConfigMap or a Secret can also appear inside a container as a folder: one file per key, with the value as its content. You know from [Docker Fundamentals: Keeping Data](https://github.com/astrona-io/ATS139) how a volume mounts a folder into a container; here the content of the folder comes from the API server.

## Mount both as volumes

Two parts make a mount: `volumes` in the pod spec says where the data comes from, and `volumeMounts` in the container says where it appears. The container of `shuttle` keeps `envFrom` for the ConfigMap, drops the `TOKEN` variable, and mounts both objects:

```yaml
    spec:
      terminationGracePeriodSeconds: 2
      containers:
      - name: app
        image: docker.io/library/busybox:1.37.0
        command: ["sh", "-c", "while true; do sleep 3600; done"]
        envFrom:
        - configMapRef:
            name: shuttle-config
        volumeMounts:
        - name: config
          mountPath: /etc/shuttle/config
        - name: secret
          mountPath: /etc/shuttle/secret
          readOnly: true
      volumes:
      - name: config
        configMap:
          name: shuttle-config
      - name: secret
        secret:
          secretName: shuttle-token
          defaultMode: 0400
```

Watch the field names: a `configMap` volume takes `name`, a `secret` volume takes `secretName`. The `name` of each volume ties it to its `volumeMounts` entry. `defaultMode: 0400` makes the files readable only by their owner.

Apply the change and look inside:

```sh
kubectl -n starfleet exec deploy/shuttle -- ls /etc/shuttle/config /etc/shuttle/secret
kubectl -n starfleet exec deploy/shuttle -- cat /etc/shuttle/config/MODE
kubectl -n starfleet exec deploy/shuttle -- cat /etc/shuttle/secret/token
```

```text
/etc/shuttle/config:
MODE
SPEED

/etc/shuttle/secret:
token
impulseT0k3n-4815
```

Each key became one file. The two values print on one line because neither file ends with a newline: the file holds exactly the value. The token is in a file now, and no longer in the environment:

```sh
kubectl -n starfleet exec deploy/shuttle -- ls -lL /etc/shuttle/secret
kubectl -n starfleet exec deploy/shuttle -- printenv TOKEN
```

```text
total 4
-r--------    1 root     root            10 Dec  1 12:25 token
command terminated with exit code 1
```

`-r--------` is mode `0400` from `defaultMode`. Only a process that opens the file reads the token; it does not travel to child processes or crash dumps the way a variable does. To mount only some keys, or to give a file another name, list them under `items` in the volume.

## Files change, variables do not

Look at the folder in detail:

```sh
kubectl -n starfleet exec deploy/shuttle -- ls -la /etc/shuttle/config
```

```text
total 0
drwxrwxrwx    3 root     root            85 Dec  1 12:25 .
drwxr-xr-x    4 root     root            34 Dec  1 12:25 ..
drwxr-xr-x    2 root     root            31 Dec  1 12:25 ..2026_12_01_12_25_51.1701352348
lrwxrwxrwx    1 root     root            32 Dec  1 12:25 ..data -> ..2026_12_01_12_25_51.1701352348
lrwxrwxrwx    1 root     root            11 Dec  1 12:25 MODE -> ..data/MODE
lrwxrwxrwx    1 root     root            12 Dec  1 12:25 SPEED -> ..data/SPEED
```

`MODE` is a symbolic link through `..data` into a folder with a time stamp. When the ConfigMap changes, the kubelet writes a new time-stamped folder and switches `..data` to it in one step, so a program never reads a half-written file. Change the ConfigMap and read both the file and the variable:

```sh
kubectl -n starfleet patch configmap shuttle-config --type merge -p '{"data":{"MODE":"warp"}}'
kubectl -n starfleet exec deploy/shuttle -- cat /etc/shuttle/config/MODE
kubectl -n starfleet exec deploy/shuttle -- printenv MODE
```

At first the file still says `impulse`. In this playground the new value arrived after 69 seconds; the kubelet checks mounted ConfigMaps and Secrets on its sync loop, so expect up to a minute or two. Then:

```text
warp
impulse
```

The file has the new value, and the variable still has the old one, until the pod restarts.

![Diagram: a ConfigMap feeds a container in two ways. As environment variables through env and envFrom, the values are copied at start, and a change needs a restart. As mounted files through volumes, the kubelet updates the files about a minute later](images/env-vs-files.svg)

An updated file helps only if the program reads it again. Some programs watch their configuration file and reload; many read it once at start, and then a restart is still needed.

## Choose a way

| | Environment variables | Mounted files |
|---|---|---|
| Good for | short settings, twelve-factor apps | config files, certificates, secrets |
| A change reaches the container | after a pod restart | after about a minute, if the program reads the file again |
| Leaks through | child processes, crash dumps, debug pages | only programs that open the file |

## Immutable ConfigMaps and Secrets

Some settings must never change under a running application, for example the configuration of one release. Mark the object `immutable: true`:

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: shuttle-release
  namespace: starfleet
immutable: true
data:
  VERSION: "1.0"
```

```sh
kubectl -n starfleet patch configmap shuttle-release --type merge -p '{"data":{"VERSION":"1.1"}}'
```

```text
The ConfigMap "shuttle-release" is invalid: data: Forbidden: field is immutable when `immutable` is set
```

To change it, create a new object such as `shuttle-release-2` and point the Deployment at it. That rollout is explicit, and the kubelet no longer has to watch the old object, which saves work in big clusters.

## Common pitfalls

> [!WARNING]
> - A `configMap` volume uses `name`; a `secret` volume uses `secretName`.
> - A mount hides whatever the image had at that path. Mount into an empty folder such as `/etc/shuttle/config`, not over `/etc`.
> - A key mounted with `subPath` is a plain copy and never updates. Restart the pod after a change.
> - Mounted files update; environment variables do not. Neither makes a program reload by itself.
