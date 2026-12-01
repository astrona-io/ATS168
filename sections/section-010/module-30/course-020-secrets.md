# Secrets

A token or a password is configuration too, but it must not end up in a manifest in Git, in a log or on a screen. Kubernetes gives such values their own kind of object, the Secret. A Secret works almost like a ConfigMap. The difference lies in how Kubernetes and its users handle it, not in some magic protection of the value.

## Create a Secret

`kubectl create secret generic` takes the same `--from-literal` and `--from-file` options as a ConfigMap:

```sh
kubectl -n starfleet create secret generic shuttle-token --from-literal=token=T0k3n-4815
kubectl -n starfleet get secrets
```

```text
secret/shuttle-token created
NAME            TYPE     DATA   AGE
shuttle-token   Opaque   1      0s
```

`generic` creates a Secret of type `Opaque`: any keys, any values. Other types check their keys, for example:

| Type | Holds | Created with |
|---|---|---|
| `Opaque` | anything | `kubectl create secret generic` |
| `kubernetes.io/tls` | a certificate `tls.crt` and its key `tls.key` | `kubectl create secret tls` |
| `kubernetes.io/dockerconfigjson` | credentials for a private image registry | `kubectl create secret docker-registry` |

## Base64 is not encryption

Look at the stored object:

```sh
kubectl -n starfleet get secret shuttle-token -o yaml
```

```text
apiVersion: v1
data:
  token: VDBrM24tNDgxNQ==
kind: Secret
metadata:
  creationTimestamp: "2026-12-01T12:25:37Z"
  name: shuttle-token
  namespace: starfleet
  resourceVersion: "3471"
  uid: 67d959f3-4962-46de-a376-86992c01b6ca
type: Opaque
```

The value looks scrambled, but it is only base64, a way to write any bytes as plain text, so that binary files such as keys fit into YAML. Anyone can turn it back, without a key or password:

```sh
kubectl -n starfleet get secret shuttle-token -o jsonpath='{.data.token}' | base64 -d
printf %s T0k3n-4815 | base64
```

```text
T0k3n-4815
VDBrM24tNDgxNQ==
```

![Diagram: T0k3n-4815 goes through base64 and becomes VDBrM24tNDgxNQ== in the Secret; anyone who reads the Secret runs base64 -d and gets T0k3n-4815 back. No key is needed](images/base64-not-encryption.svg)

`printf %s` matters: `echo` adds a newline, and the newline would become part of the encoded value. When you write a Secret manifest by hand, you can put plain text under `stringData` instead of `data`, and the API server encodes it for you.

`kubectl describe` is the polite view. It shows the keys and their sizes, never the values:

```text
Name:         shuttle-token
Namespace:    starfleet
Labels:       <none>
Annotations:  <none>

Type:  Opaque

Data
====
token:  10 bytes
```

## What protects a Secret

A Secret is a separate kind, so a cluster can treat it more carefully than a ConfigMap. The value is protected only as far as the cluster does that:

- **Access rules (RBAC).** Give `get` and `list` on Secrets only to the people and programs that need them. Anyone who can read a Secret, or create a pod that mounts it, can read its value.
- **Encryption at rest.** By default the API server stores Secrets in etcd as they are. An administrator can configure the API server to encrypt them before they are written.
- **Kept out of Git.** A Secret manifest in a repository is a published password. Teams keep the real values in an external secret store and sync them into the cluster, or commit them only in encrypted form.
- **Only on the nodes that need it.** The kubelet fetches a Secret only for pods on its node, and keeps mounted Secrets in memory, not on disk.

## A Secret as an environment variable

A container reads a Secret key the same way as a ConfigMap key, with `secretKeyRef` instead of `configMapKeyRef`:

```yaml
        env:
        - name: TOKEN
          valueFrom:
            secretKeyRef:
              name: shuttle-token
              key: token
```

```sh
kubectl -n starfleet exec deploy/shuttle -- printenv TOKEN
kubectl -n starfleet get deployment shuttle -o jsonpath='{.spec.template.spec.containers[0].env}'
```

```text
T0k3n-4815
[{"name":"TOKEN","valueFrom":{"secretKeyRef":{"key":"token","name":"shuttle-token"}}}]
```

The Deployment holds only the reference; the value stays in the Secret. Inside the container, the variable is plain text. Environment variables leak easily: a crash report that dumps the environment, a debug page, a child process that inherits them all. That is why many teams hand secrets to a program as files instead, which the next part shows. `envFrom` with a `secretRef` works too, and imports every key.

## Common pitfalls

> [!WARNING]
> - Base64 hides nothing. Treat `kubectl get secret -o yaml` output like the password itself.
> - `echo token | base64` encodes a trailing newline. Use `printf %s` or `echo -n`, or `stringData` in a manifest.
> - Never commit a Secret manifest with real values to Git.
> - Permission to create pods in a namespace is permission to read its Secrets, because a pod can mount any Secret in its namespace.
