---
title: Why Each Step Works
order: 1
summary: How the Service finds the pods, why the DNS name works from the probe pod, and what a node port opens.
---

# Why Each Step Works

This page explains what each step of the solution changes in the cluster. Read it after you finished the lab, or when a check stays red and you want to know why.

## Why the Service reaches both pods

The Service has no link to the Deployment. Its `selector` `app: scout` matches the labels in the pod template, so the EndpointSlice controller lists every ready pod with that label. kube-proxy on each node reads the EndpointSlice and forwards connections to `scout:80` to one of the pods on `targetPort` 80. The `scout-service` check reads the same EndpointSlice and then sends a request from `probe`.

## Why the name resolves

CoreDNS creates the record `scout.starfleet-168-010-01-01.svc.cluster.local` for the Service. The pod `probe` runs in the same namespace, so its search list also completes the short names `scout`, `scout.starfleet-168-010-01-01` and `scout.starfleet-168-010-01-01.svc`. Any of these works as `upstream`. The full name is the safest choice, because it also works from other namespaces. An IP address would work today but break when the Service is recreated, which is why the check refuses it.

## What the node port opens

A NodePort Service is a ClusterIP Service plus one port on every node. kube-proxy opens port 30080 on both nodes, also on the control plane node where no `scout` pod runs, and forwards to the pods. The check requests the port on the internal address of each node from `probe`, which can reach the node network of kind.
