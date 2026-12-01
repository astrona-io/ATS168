---
title: Why Each Step Works
order: 1
summary: Why the claim waits, how it binds, and how boot.log proves the data outlived a pod.
---

# Why Each Step Works

This page explains what each step of the solution changes in the cluster. Read it after you finished the lab, or when a check stays red and you want to know why.

## Why the claim stays Pending first

The StorageClass `standard` uses the binding mode `WaitForFirstConsumer`. Its provisioner creates the volume as a folder on a node's disk, so it waits until the scheduler has picked a node for a pod that uses the claim. A `Pending` claim before step 3 is expected.

## How the claim binds

Changing the volume of the pod template starts a new pod that uses the claim. The scheduler places it, the provisioner `rancher.io/local-path` creates a PersistentVolume on that node, and the claim is bound to it. The `claim-bound` check reads the size, access mode and class of the claim and its `Bound` phase.

## Why only the volume changes

The volume keeps its name `data`, so the existing `volumeMounts` entry still mounts it at `/data`. Only the source of the volume changes, from an empty folder that lives with the pod to a claim that lives on its own. The `mounted` check confirms the claim is at `/data` and no `emptyDir` is left.

## How boot.log proves the data survived

Every start of the container appends the pod name to `/data/boot.log`. On an `emptyDir`, a new pod starts with an empty folder, so the file only ever holds one name. On the claim, the file is kept, so after you delete the pod it holds the deleted pod's name and the new one. The `log-kept` check reads `captain.log` and `boot.log` in the current pod and requires a second pod name, which only a volume that outlived a pod can show.
