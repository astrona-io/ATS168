# HTTP Into The Cluster

Most traffic that comes into a cluster from outside is HTTP: browsers, mobile apps, other companies' systems. HTTP requests carry more than an address and a port. Each request names a host, such as `fleet.example.com`, and a path, such as `/bridge/status`. A router that reads those fields can send many applications through one address. If HTTP requests and status codes are new to you, read [Networking Fundamentals: HTTP, Load Balancing And Troubleshooting](https://github.com/astrona-io/ATS159) first.

## One entry point instead of many load balancers

With only Services, every public application needs a LoadBalancer Service, and every LoadBalancer Service gets its own load balancer, its own address and its own bill. Certificates for HTTPS must be set up in many places.

A layer-7 router fixes that. Layer 7 is the application layer, where HTTP lives. One router, with one load balancer in front of it, receives all requests and decides by host and path which Service gets each one. The Services behind it stay ClusterIP.

![Diagram: on the left, each application has its own load balancer; on the right, one load balancer sends all requests to one HTTP router, which sends /bridge to the bridge Service and /scout to the scout Service](images/one-entry-point.svg)

In Kubernetes, you describe the routing rules as objects, and a controller programs a proxy, such as Envoy or nginx, from them. Two APIs exist for those rules: Ingress, the older one, and the Gateway API, the newer one.

## The Ingress API

An Ingress lists rules: for a host and a path, which Service and port get the request. Here is one that sends `/bridge` to `bridge` and `/scout` to `scout`:

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: fleet
  namespace: starfleet
spec:
  rules:
  - http:
      paths:
      - path: /bridge
        pathType: Prefix
        backend:
          service:
            name: bridge
            port:
              number: 80
      - path: /scout
        pathType: Prefix
        backend:
          service:
            name: scout
            port:
              number: 80
```

Apply it in the playground and list it:

```sh
kubectl apply -f fleet-ingress.yaml
kubectl -n starfleet get ingress
```

```text
NAME    CLASS    HOSTS   ADDRESS   PORTS   AGE
fleet   <none>   *                 80      2s
```

The object exists, but `ADDRESS` stays empty and nothing routes any traffic. The Ingress API is built into Kubernetes, but the proxy that acts on it is not. You need an Ingress controller, such as ingress-nginx or Traefik, and none is installed here:

```sh
kubectl get ingressclass
```

```text
No resources found
```

An IngressClass names the controller that serves an Ingress; `spec.ingressClassName` picks it. Remove the unused Ingress:

```sh
kubectl -n starfleet delete ingress fleet
```

## Where Ingress falls short

Ingress has been stable since Kubernetes 1.19 and runs in countless clusters, so you will meet it. Its design has limits that showed over the years:

- The spec covers only host and path routing. Everything else, such as header matching, traffic splitting, timeouts or redirects, is configured with annotations that differ from controller to controller. An Ingress written for one controller often does not work with another.
- One object holds everything. The team that runs the entry point and the teams that own the applications must all edit Ingress objects of the same shape, with no clear split of who may change what.
- It speaks HTTP and HTTPS only. TCP, UDP and gRPC need custom resources of each controller.

The Kubernetes project froze the Ingress API: it stays supported, but new features go into the Gateway API. New clusters and new applications should use the Gateway API. The next part shows its objects.

## Common pitfalls

> [!WARNING]
> - An Ingress or a Gateway does nothing on its own; a controller must be installed that serves it.
> - Annotations of one Ingress controller are ignored by another. Moving an Ingress between controllers means rewriting its annotations.
> - `pathType: Prefix` matches whole path segments: `/bridge` matches `/bridge` and `/bridge/x`, not `/bridgework`.
