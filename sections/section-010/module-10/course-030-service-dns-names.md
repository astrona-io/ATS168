# Service DNS Names

An address such as `10.96.213.10` stays stable for the life of a Service, but you still would not want to write it into a configuration file. If someone deletes and recreates the Service, it gets a new address. Clients use names instead, and the cluster DNS turns a Service name into its address. If DNS records and resolvers are new to you, read [Networking Fundamentals: Name Resolution And DNS](https://github.com/astrona-io/ATS157) first; this part uses the same ideas inside a cluster.

## The cluster DNS server

Every Kubernetes cluster runs a DNS server, almost always CoreDNS. It runs as pods in the `kube-system` namespace, behind a Service of its own:

```sh
kubectl -n kube-system get pods -l k8s-app=kube-dns -o wide
kubectl -n kube-system get service kube-dns
```

```text
NAME                       READY   STATUS    RESTARTS   AGE   IP           NODE                                            NOMINATED NODE   READINESS GATES
coredns-7d764666f9-5dr5h   1/1     Running   0          91s   10.244.0.3   astro-ats-168-playground-010-01-control-plane   <none>           <none>
coredns-7d764666f9-lwxkj   1/1     Running   0          91s   10.244.0.4   astro-ats-168-playground-010-01-control-plane   <none>           <none>
NAME       TYPE        CLUSTER-IP   EXTERNAL-IP   PORT(S)                  AGE
kube-dns   ClusterIP   10.96.0.10   <none>        53/UDP,53/TCP,9153/TCP   96s
```

The Service keeps the old name `kube-dns` for compatibility. CoreDNS watches the API server for Services, and creates a DNS record for each one as soon as it exists.

## What a pod is told

When the kubelet starts a pod, it writes the pod's `/etc/resolv.conf`, the file that tells programs which DNS server to ask:

```sh
kubectl -n starfleet exec probe -- cat /etc/resolv.conf
```

```text
search starfleet.svc.cluster.local svc.cluster.local cluster.local dns.podman localdomain
nameserver 10.96.0.10
options ndots:5
```

- `nameserver 10.96.0.10` is the `kube-dns` Service. Every lookup in the pod goes to CoreDNS.
- `search` lists suffixes to try for a short name. The first one holds the namespace of the pod, `starfleet`. The last two entries come from the machine that runs kind and differ from host to host.
- `ndots:5` means: a name with fewer than five dots is tried with each search suffix first.

## The full name of a Service

Every Service gets the name `<service>.<namespace>.svc.cluster.local`. `cluster.local` is the default cluster domain. Look up the full name of `scout`:

```sh
kubectl -n starfleet exec probe -- nslookup scout.starfleet.svc.cluster.local
```

```text
Server:		10.96.0.10
Address:	10.96.0.10:53


Name:	scout.starfleet.svc.cluster.local
Address: 10.96.213.10
```

CoreDNS answers with the cluster address of the Service, `10.96.213.10`. A headless Service would return the pod addresses instead.

## Short names and the search list

You rarely type the full name. From a pod in the same namespace, the short name is enough, because the search list adds `starfleet.svc.cluster.local`:

```sh
kubectl -n starfleet exec probe -- curl -s http://scout | grep '<title>'
```

```text
<title>Welcome to nginx!</title>
```

![Diagram: the probe pod in namespace starfleet asks for scout; the search list turns it into scout.starfleet.svc.cluster.local, CoreDNS returns the Service address, and the connection goes to the Service. A pod in namespace harbor must ask for scout.starfleet](images/service-dns.svg)

The short name only works inside the namespace of the Service. To see that, create a second namespace with a pod in it:

```sh
kubectl create namespace harbor
kubectl -n harbor run caller --image=docker.io/curlimages/curl:8.22.0 --command -- sleep infinity
kubectl -n harbor wait --for=condition=Ready pod/caller
kubectl -n harbor exec caller -- curl -sS -m 5 http://scout
```

```text
curl: (6) Could not resolve host: scout
command terminated with exit code 6
```

The search list of `caller` starts with `harbor.svc.cluster.local`, and no Service `scout` exists in `harbor`. Add the namespace to the name:

```sh
kubectl -n harbor exec caller -- curl -s -o /dev/null -w '%{http_code}\n' http://scout.starfleet
kubectl -n harbor exec caller -- curl -s -o /dev/null -w '%{http_code}\n' http://scout.starfleet.svc.cluster.local
```

```text
200
200
```

`scout.starfleet` works because the search suffix `svc.cluster.local` completes it. The full name always works, from any namespace. Remove the extra namespace with `kubectl delete namespace harbor`.

## Which name to use

- Same namespace: the short name, `scout`. Your manifests keep working when you deploy the whole application into another namespace.
- Another namespace: `scout.starfleet`, or the full name when you want to be explicit.
- The port is not part of the name. A client uses the Service `port`, here 80, so `http://scout` is enough; a Service on port 8080 needs `http://scout:8080`.

Applications usually read such a name from configuration, often from a ConfigMap, which a later module covers. The lab of this module asks for exactly that: a Service, its DNS name in a ConfigMap, and a NodePort.

## Common pitfalls

> [!WARNING]
> - A short name only resolves inside the namespace of the Service. From another namespace, add `.<namespace>`.
> - `nslookup scout` in a busybox or curl image may print NXDOMAIN lines for the search suffixes it tried, even when the first answer is right. Trust the `Name:` and `Address:` lines.
> - `ping` does not work against a Service name; test with `curl` or `nc` on the Service port.
> - A Service name resolves even when no pod is ready. If the name resolves but connections fail, check the EndpointSlice.
