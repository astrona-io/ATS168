# Services And DNS

A Deployment keeps your pods running, and it replaces a pod the moment it fails. Every new pod gets a new IP address. So how does another pod, or a user, find the application when its addresses keep changing? Kubernetes answers with the Service: one stable name and address in front of a changing group of pods.

This module shows how a Service finds its pods, which Service types exist for traffic inside and outside the cluster, and how the cluster DNS turns a Service name into its address.

**KCNA link:** Kubernetes Fundamentals — Networking

## What you will learn

After this module, you can:

- explain why clients should not use pod IP addresses, and how a Service selects its pods with labels;
- read the EndpointSlices that list the pods behind a Service;
- choose between the Service types ClusterIP, NodePort and LoadBalancer;
- reach a Service by its DNS name from a pod in the same namespace and from another namespace.

## How the module is laid out

**Why Services Exist** shows pod addresses changing and puts a ClusterIP Service in front of them. **Service Types** opens the Service to traffic from outside the pod network with NodePort and LoadBalancer. **Service DNS Names** explains the names the cluster DNS creates for every Service. A graded lab follows that part, and a knowledge check closes the module.

## Before you start

You should be able to apply a manifest and list pods with `kubectl`, and you should know what labels and selectors are. This module builds on ideas from the Foundation courses:

- IP addresses and subnets, from [Networking Fundamentals: IP Addressing](https://github.com/astrona-io/ATS155).
- Ports, TCP and UDP, from [Networking Fundamentals: Ports, TCP And UDP](https://github.com/astrona-io/ATS156).
- DNS names, records and resolvers, from [Networking Fundamentals: Name Resolution And DNS](https://github.com/astrona-io/ATS157). The last part of this module relies on it.
- Publishing a container port, from [Docker Fundamentals: Running Containers](https://github.com/astrona-io/ATS138), and the first look at Services in [Podman Fundamentals: Toward Kubernetes And Services](https://github.com/astrona-io/ATS147).

## Your playground

Your playground is a kind cluster with one control plane node and one worker node. The namespace `starfleet` runs the Deployment `scout`, two nginx pods with the label `app: scout`, and the pod `probe`, which has `curl` and `nslookup` for sending requests from inside the cluster. No Service exists yet; you create each one while you read.

Start your playground now and keep it running while you read:

<!-- astrona:playground -->
