# Summary

Pods come and go, and every new pod gets a new IP address, so clients never use pod addresses. A Service gives a group of pods one stable virtual address and one name. Its `selector` picks the pods by label; a controller lists the ready pods in EndpointSlices; and kube-proxy on every node forwards each connection to the Service `port` to one of those pods on the `targetPort`. A Service whose selector matches no pod has an empty EndpointSlice, and connections to it fail.

The Service type decides who can reach it. ClusterIP, the default, works only inside the cluster. NodePort adds one port in the range 30000 to 32767 on every node. LoadBalancer adds a request for an external load balancer, which a cloud controller fulfills; on kind its `EXTERNAL-IP` stays `<pending>`. A headless Service, `clusterIP: None`, has no virtual address and returns the pod addresses.

CoreDNS, behind the `kube-dns` Service, gives every Service the name `<service>.<namespace>.svc.cluster.local`. The kubelet writes the pod's `/etc/resolv.conf` with a search list that starts with the pod's own namespace, so the short name works in the same namespace, and `<service>.<namespace>` works from anywhere in the cluster.

Key facts to remember:

- A Service selects pods by label; check `kubectl get endpointslices` when it does not answer.
- `port` is what clients use; `targetPort` is where the container listens.
- ClusterIP is internal, NodePort opens a port on every node, LoadBalancer asks the cloud for an address.
- The full DNS name is `<service>.<namespace>.svc.cluster.local`.
- Use the short name in the same namespace, `<service>.<namespace>` across namespaces.

<!-- astrona:playground:destroy -->
