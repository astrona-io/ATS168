---
title: Common Mistakes
order: 2
summary: The mistakes that keep a check red in this lab, and how to fix each one.
---

# Common Mistakes

Each mistake below keeps one check red. The fix is always one or two commands.

## The new pod stays in `CreateContainerConfigError`

The Deployment names a ConfigMap, Secret or key that does not exist, often a typo. Read the event:

```sh
kubectl -n starfleet-168-010-03-01 describe pods -l app=shuttle | grep -A3 Events
```

Create the missing object or fix the name in the manifest. The kubelet retries on its own.

## `config-map` says the pod does not see `MODE=warp`

The ConfigMap was changed after the pod started. Environment variables are copied at start, so restart the pods:

```sh
kubectl -n starfleet-168-010-03-01 rollout restart deployment/shuttle
```

## `secret-mounted` says to mount at `/etc/shuttle`

The `mountPath` is `/etc/shuttle/token`. A volume mount is a folder; with that path the file would be `/etc/shuttle/token/token`. Use `mountPath: /etc/shuttle`.

## The Secret holds the wrong value

`echo T0k3n-4815 | base64` encodes a trailing newline, and a Secret written by hand with that value does not match. Create the Secret with `kubectl create secret generic --from-literal`, or put the plain value under `stringData`.

## `TOKEN` is still in the environment

The `TOKEN` entry was changed to a `secretKeyRef` instead of removed, or the Secret was imported with `envFrom`. Both put the token back into the environment. Delete the entry; the file is the only place the token belongs.
