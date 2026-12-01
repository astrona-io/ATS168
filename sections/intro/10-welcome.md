# Welcome To The Course

Welcome, and thank you for joining. A Deployment keeps your pods running, but on its own it does not make an application usable. Other pods and users must be able to reach it, it needs its settings and secrets, and some applications must keep their data when a pod is replaced. This course covers those three needs: networking, configuration and storage.

This page tells you who the course is for, what you will be able to do, and how the course works. Read it once before you start. It takes about five minutes.

## Who this course is for

This course is for people who have started with Kubernetes. You should be able to create a Deployment from a manifest with `kubectl apply`, list pods and read their logs, as taught in the earlier courses of the track. You should also know what an IP address, a port and a DNS name are; the [Networking Fundamentals](https://github.com/astrona-io/ATS154) courses explain them. The course explains every new Kubernetes term the first time it appears.

The course is part of the Kubernetes Fundamentals track of Astrona.io, and it is worth 25% of the track. The track has no exam of its own. It follows the curriculum of the Kubernetes and Cloud Native Associate (KCNA) exam from the Cloud Native Computing Foundation (CNCF) and the Linux Foundation, so it is also a good start if you plan to take that exam later. Each module names the part of the KCNA curriculum it covers.

## What you will be able to do

When you finish, you will be able to:

- Give a group of pods one stable address with a Service, and choose between the ClusterIP, NodePort and LoadBalancer types.
- Reach a Service from another pod by its DNS name, in the same namespace and in another one.
- Route HTTP requests into the cluster by host name and path with the Gateway API, and explain how it relates to Ingress.
- Configure an application from a ConfigMap and a Secret, as environment variables and as mounted files.
- Explain why a Secret is encoded, not encrypted.
- Keep data across pod restarts with a PersistentVolumeClaim, and explain PersistentVolumes and StorageClasses.

## Words you will see

A few words come back on almost every page. The course uses the real Kubernetes terms, because these are the words you meet in the documentation, in the logs and in `kubectl` output.

- **Pod:** the smallest unit Kubernetes runs. A pod holds one or more containers that share a network address.
- **Deployment:** an object that keeps a number of identical pods running and replaces them when they fail.
- **Label and selector:** a label is a key and value on an object, such as `app: scout`; a selector picks every object with matching labels.
- **Service:** an object that gives a group of pods one stable name and address.
- **Gateway and HTTPRoute:** objects of the Gateway API that bring HTTP traffic from outside into the cluster and send it to Services.
- **ConfigMap and Secret:** objects that hold settings and sensitive values for pods.
- **Volume:** a directory that a container can use, with a lifetime set by its type.
- **PersistentVolumeClaim:** a request for storage that outlives any single pod.

Each module defines the other terms it needs when they first appear.

## The example application

Every example and lab uses the same small set of names, so you can focus on Kubernetes and not on a new application each time. The workloads have short names: `bridge`, `scout`, `shuttle`, `logbook` and `probe`. Most of them run in a namespace called `starfleet`, and `probe` is a small pod with `curl` for sending requests from inside the cluster.

The names have no technical meaning. They are just easy to tell apart in a command or a log line. In a lab, the namespace names get a number at the end, for example `starfleet-168-010-01-01`, so that each lab has its own namespace and labs never get in each other's way.

## How the course is laid out

The course is one section with several modules, and each module covers one topic. A module has four kinds of pages. The landing page lists the goals, what you should know first and the order of the parts. The parts do the real teaching, one idea per part. A graded lab comes right after the part it practises. The summary page closes the module and repeats the key ideas.

Every module comes with a playground. A playground is a private, ungraded practice environment that runs on your machine. Here it is a kind cluster: kind (Kubernetes in Docker) is a tool that runs each Kubernetes node as a container, and a cluster starts in about a minute. You use the playground to follow the hands-on steps in the parts. Labs run in their own separate cluster, so you can try things in the playground without any risk to your lab score.

## How to read a page

Each part reads like a short chapter of a book. It opens with the problem it solves, explains how Kubernetes works, and then shows it on the playground. You run each command yourself and compare your output with the output on the page. Names that Kubernetes makes up, such as the random end of a pod name, IP addresses and ages such as `15s` are different on your screen.

Each part ends with a "Common pitfalls" box. It lists the mistakes people make most often with that topic. Read it carefully, because many problems in real clusters come from exactly these details.

When you reach a lab, try to solve the task on your own first. The task tells you what the result must look like, and the platform checks your cluster when you submit. Open the solution only when you are done or truly stuck.

Ready? The next page shows you how to set up your machine for the course.
