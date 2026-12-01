---
title: Why Each Step Works
order: 1
summary: How the container reads MODE from the ConfigMap, how the Secret becomes a file, and why the token left the environment.
---

# Why Each Step Works

This page explains what each step of the solution changes in the cluster. Read it after you finished the lab, or when a check stays red and you want to know why.

## Why the objects come first

A pod that refers to a missing ConfigMap or Secret cannot start: its container stays in `CreateContainerConfigError`. Creating `shuttle-config` and `shuttle-token` before changing the Deployment means the new pod starts at once.

## How MODE reaches the container

`configMapKeyRef` tells the kubelet to read the key `MODE` of `shuttle-config` when it starts the container and to set the variable from it. The value is copied once, so the old pod with `MODE=cruise` keeps its value; the change of the pod template starts a new pod, and that one sees `warp`. `envFrom` with `configMapRef: shuttle-config` would work as well. The `config-map` check accepts both and runs `printenv MODE` in the running pod.

## How the Secret becomes a file

The volume `token` takes its content from the Secret `shuttle-token`: one file per key, so the key `token` becomes the file `token`. Mounting the volume at `/etc/shuttle` puts it at `/etc/shuttle/token`. The kubelet decodes the base64 value, so the file holds the plain token. The `secret-mounted` check reads the Secret, the volume, the mount path and then the file itself.

## Why the token left the environment

Removing the `TOKEN` entry removes the value from the Deployment manifest, so it no longer shows in `kubectl get deployment -o yaml`, and from the environment, so child processes and crash reports cannot leak it. The `token-not-in-env` check reads both the manifest and `printenv TOKEN` in the running pod. A `secretKeyRef` would keep the value out of the manifest, but not out of the environment, so the check also rejects that.
