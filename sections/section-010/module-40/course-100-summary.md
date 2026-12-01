# Summary

A container writes to a filesystem that starts fresh from its image, so anything it writes there is lost when the container restarts or the pod is replaced. A volume belongs to the pod: an `emptyDir` survives a container restart but is deleted with the pod. Data that must outlive the pod needs storage outside it.

Kubernetes splits that storage into three objects. A PersistentVolume is one piece of real storage, cluster-wide. A PersistentVolumeClaim is a request in a namespace for a size, an access mode and a class. A StorageClass names the provisioner that creates volumes on demand, its reclaim policy and its binding mode. A pod mounts the claim, and the claim is bound to exactly one volume. With `WaitForFirstConsumer`, the claim stays `Pending` until a pod uses it, so the volume is created on the node where the pod runs.

The claim does not belong to any pod, so a replacement pod mounts the same data again. The finalizer `kubernetes.io/pvc-protection` keeps a claim while a pod uses it. When the claim goes, the reclaim policy decides the volume's fate: `Delete` removes the data, `Retain` keeps it for an administrator. StatefulSets give each replica its own claim through `volumeClaimTemplates`.

Key facts to remember:

- Container filesystem: lost on container restart. `emptyDir`: lost with the pod. Claim: kept until the claim is deleted.
- PV is cluster-wide real storage; PVC is a namespaced request; StorageClass creates PVs on demand.
- Access modes: `ReadWriteOnce` (one node), `ReadOnlyMany`, `ReadWriteMany`, `ReadWriteOncePod` (one pod).
- Reclaim policy `Delete` deletes the data with the claim; `Retain` keeps the volume.
- A `Pending` claim with `WaitForFirstConsumer` is waiting for a pod, not broken.

<!-- astrona:playground:destroy -->
