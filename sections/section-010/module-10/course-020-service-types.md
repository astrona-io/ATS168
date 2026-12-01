# Service Types

The Service `scout` from the previous part has the type ClusterIP. Its address works only inside the cluster: from pods, and from the nodes. That is the right choice for most Services, because most traffic in a cluster goes from one application to another. Traffic from outside needs a different type. This part shows the three types you meet most, and how each one builds on the one before.

![Diagram: three nested layers; a ClusterIP Service is reachable inside the cluster, a NodePort Service adds a port on every node, and a LoadBalancer Service adds an external load balancer in front of the node ports](images/service-types.svg)

## ClusterIP: inside the cluster

ClusterIP is the default type, so a Service without a `type` field is a ClusterIP Service. It gets a virtual address from the Service range, here `10.96.213.10`, and every pod in the cluster can connect to it. Nothing outside the cluster can. Use ClusterIP for databases, internal APIs and every backend that only other pods call.

## NodePort: a port on every node

A NodePort Service is a ClusterIP Service plus one extra port, opened on every node of the cluster. A connection to any node's address on that port reaches the Service. Write `scout-nodeport.yaml`:

```yaml
apiVersion: v1
kind: Service
metadata:
  name: scout-nodeport
  namespace: starfleet
spec:
  type: NodePort
  selector:
    app: scout
  ports:
  - port: 80
    targetPort: 80
    nodePort: 30080
```

`nodePort` must be in the node port range, `30000` to `32767` by default. Leave it out and Kubernetes picks a free port for you. Apply the file:

```sh
kubectl apply -f scout-nodeport.yaml
kubectl -n starfleet get service scout-nodeport
```

```text
NAME             TYPE       CLUSTER-IP     EXTERNAL-IP   PORT(S)        AGE
scout-nodeport   NodePort   10.96.108.54   <none>        80:30080/TCP   0s
```

`80:30080/TCP` reads as: Service port 80, node port 30080. The Service still has its own cluster address too. Now find the addresses of the nodes:

```sh
kubectl get nodes -o wide
```

```text
NAME                                            STATUS   ROLES           AGE   VERSION   INTERNAL-IP   EXTERNAL-IP   OS-IMAGE                         KERNEL-VERSION           CONTAINER-RUNTIME
astro-ats-168-playground-010-01-control-plane   Ready    control-plane   94s   v1.35.0   10.89.0.24    <none>        Debian GNU/Linux 12 (bookworm)   7.1.4-200.fc44.aarch64   containerd://2.2.0
astro-ats-168-playground-010-01-worker          Ready    <none>          80s   v1.35.0   10.89.0.23    <none>        Debian GNU/Linux 12 (bookworm)   7.1.4-200.fc44.aarch64   containerd://2.2.0
```

The nodes of a kind cluster are containers on your machine, so their addresses live on the container network of Podman or Docker. Request port 30080 on both nodes from the `probe` pod, which can reach that network. Use the addresses from your own output:

```sh
kubectl -n starfleet exec probe -- curl -s -o /dev/null -w '%{http_code}\n' http://10.89.0.23:30080
kubectl -n starfleet exec probe -- curl -s -o /dev/null -w '%{http_code}\n' http://10.89.0.24:30080
```

```text
200
200
```

Both nodes answer, even the control plane node, where no `scout` pod runs. kube-proxy opens the port on every node and forwards the connection to a pod wherever it runs. On a cluster of real machines, a client on the same network would use a node address the same way.

NodePort is simple, but clients must know a node address, and a node can go away. It is handy for tests and small setups. For a public application, you want one stable address in front of all nodes.

## LoadBalancer: an address from the cloud

A LoadBalancer Service is a NodePort Service plus a request for an external load balancer. On a cloud provider, a controller sees the request, creates a load balancer in that cloud, points it at the node ports, and writes the public address into the Service. Write `scout-lb.yaml` with `type: LoadBalancer`, the same selector and port 80, then apply it and list all Services:

```sh
kubectl apply -f scout-lb.yaml
kubectl -n starfleet get services
```

```text
NAME             TYPE           CLUSTER-IP     EXTERNAL-IP   PORT(S)        AGE
scout            ClusterIP      10.96.213.10   <none>        80/TCP         27s
scout-lb         LoadBalancer   10.96.28.221   <pending>     80:30924/TCP   3s
scout-nodeport   NodePort       10.96.108.54   <none>        80:30080/TCP   4s
```

`scout-lb` got a cluster address and a node port, `30924`, chosen by Kubernetes. Its `EXTERNAL-IP` stays `<pending>`: a kind cluster on your laptop has no cloud controller that creates load balancers. On a managed cluster in a cloud, the address appears after a minute or so. On your own hardware, a project such as MetalLB fills the same role. Delete the Service with `kubectl -n starfleet delete service scout-lb`.

## Headless Services, briefly

One more form exists. A Service with `clusterIP: None` is headless: it gets no virtual address, and its DNS name returns the addresses of the pods themselves. Headless Services are used with StatefulSets, where each pod needs a name of its own, for example a database with one primary. You will not need one in this course, but you will see the word in the documentation.

## Choosing a type

| Type | Reachable from | Typical use |
|---|---|---|
| ClusterIP | pods and nodes in the cluster | internal backends, databases |
| NodePort | anything that can reach a node address | tests, small clusters, the base of a load balancer |
| LoadBalancer | the outside world, through a cloud load balancer | one public TCP or UDP service |

Each LoadBalancer Service gets its own load balancer, which costs money on a cloud. For web traffic, most clusters run one entry point for HTTP that routes by host name and path to many ClusterIP Services. The next module covers that entry point, Ingress and the Gateway API.

## Common pitfalls

> [!WARNING]
> - A `nodePort` outside `30000-32767` is rejected. Leave the field out unless you need a fixed port.
> - Two Services cannot use the same `nodePort`; the second apply fails.
> - `EXTERNAL-IP <pending>` on kind or on bare metal is expected. It does not mean the Service is broken; the ClusterIP and node port still work.
> - Port numbers in `PORT(S)` read Service port first, then node port: `80:30080/TCP`.
