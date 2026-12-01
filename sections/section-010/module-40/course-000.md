# Volumes And Persistent Storage

A container starts from its image every time. Anything it wrote to its own filesystem is gone when it is replaced, and Kubernetes replaces pods all the time: on a rollout, after a crash, when a node is drained. Logs can go to a log system, but a database, an upload folder or a game save must survive. Volumes give pods storage that outlives a container, and persistent volumes give them storage that outlives the pod.

This module shows how long data lives in each place, how a PersistentVolumeClaim asks for storage, and how a StorageClass creates it.

**KCNA link:** Kubernetes Fundamentals — Storage

## What you will learn

After this module, you can:

- explain what happens to data in the container filesystem and in an `emptyDir` volume when a container restarts or a pod is replaced;
- describe PersistentVolumes, PersistentVolumeClaims and StorageClasses, and how dynamic provisioning connects them;
- read access modes and reclaim policies;
- mount a claim into a Deployment and keep data across pod restarts.

## How the module is laid out

**Volumes And Pod Lifetime** loses a file twice and introduces `emptyDir`. **PersistentVolumes, Claims And StorageClasses** explains the three objects and the fields that decide where data lives. **Use A Claim In A Pod** mounts a claim into a Deployment, proves the data survives, and shows what deleting the claim does. A graded lab follows that part, and a knowledge check closes the module.

## Before you start

You should know Deployments and how to run a command in a pod with `kubectl exec`. This module also builds on ideas from the Foundation courses:

- Docker volumes and bind mounts, and why data in a container is lost with the container, from [Docker Fundamentals: Keeping Data](https://github.com/astrona-io/ATS139).
- The same idea with Podman, including named volumes, from [Podman Fundamentals: Building Images And Keeping Data](https://github.com/astrona-io/ATS145).
- Mount points, folders and file permissions, from [Linux Fundamentals: Files And The Filesystem](https://github.com/astrona-io/ATS149).

## Your playground

Your playground is a kind cluster with one control plane node and one worker node. kind installs a StorageClass `standard`, which creates volumes as folders on the node's disk. The namespace `starfleet` runs the Deployment `logbook`: one busybox container that waits, so you can run commands in it. It has no volume yet.

Start your playground now and keep it running while you read:

<!-- astrona:playground -->
