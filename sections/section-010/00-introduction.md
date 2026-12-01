# Networking, Configuration And Storage

A Deployment keeps a set of pods running, but pods come and go, and each new pod gets a new IP address. This section shows how Kubernetes connects pods to each other and to the outside world, how it hands settings and secrets to them, and how it keeps data safe when a pod is replaced.

The section starts with Services. A Service gives a group of pods one stable name and address, and the cluster DNS turns that name into the address. You expose a Deployment and reach it from another pod by name.

Next, you bring HTTP traffic into the cluster. Ingress was the first API for this; the Gateway API is the newer standard. You install a Gateway and route two paths to two Services.

Then you separate configuration from the image. ConfigMaps hold settings and Secrets hold sensitive values, and a pod reads both as environment variables or as files.

Last, you give pods storage that outlives them. Volumes, PersistentVolumes, PersistentVolumeClaims and StorageClasses let data survive when a pod is deleted and started again.

## What you will learn

When you finish this section, you will be able to:

- Expose a Deployment with a Service of type ClusterIP, NodePort or LoadBalancer, and reach it by its DNS name.
- Explain how a Service finds its pods through labels, selectors and EndpointSlices.
- Route HTTP requests by path to different Services with a Gateway and an HTTPRoute, and explain why the Gateway API follows Ingress.
- Configure a pod from a ConfigMap and a Secret, as environment variables and as mounted files, and explain that base64 is not encryption.
- Keep data across pod restarts with a PersistentVolumeClaim, and explain how a StorageClass provisions a PersistentVolume.
