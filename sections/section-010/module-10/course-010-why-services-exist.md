# Why Services Exist

Every pod in Kubernetes gets its own IP address, and every pod can reach every other pod at that address. That sounds like all you need. This part shows why it is not, and how a Service fixes the problem.

## Pod addresses change

List the pods of the playground with their addresses:

```sh
kubectl -n starfleet get pods -o wide
```

```text
NAME                     READY   STATUS    RESTARTS   AGE   IP           NODE                                     NOMINATED NODE   READINESS GATES
probe                    1/1     Running   0          10s   10.244.1.4   astro-ats-168-playground-010-01-worker   <none>           <none>
scout-69bc7cfb7c-dg58z   1/1     Running   0          10s   10.244.1.2   astro-ats-168-playground-010-01-worker   <none>           <none>
scout-69bc7cfb7c-skcj4   1/1     Running   0          10s   10.244.1.3   astro-ats-168-playground-010-01-worker   <none>           <none>
```

The two `scout` pods run nginx. From the `probe` pod, you can request the first one by its IP address. Use the address from your own output:

```sh
kubectl -n starfleet exec probe -- curl -s http://10.244.1.2 | grep '<title>'
```

```text
<title>Welcome to nginx!</title>
```

It works. Now delete that pod, as a crash or a node failure would, and list the pods again:

```sh
kubectl -n starfleet delete pod scout-69bc7cfb7c-dg58z
kubectl -n starfleet get pods -l app=scout -o wide
```

```text
NAME                     READY   STATUS    RESTARTS   AGE   IP           NODE                                     NOMINATED NODE   READINESS GATES
scout-69bc7cfb7c-f5gcb   1/1     Running   0          1s    10.244.1.5   astro-ats-168-playground-010-01-worker   <none>           <none>
scout-69bc7cfb7c-skcj4   1/1     Running   0          28s   10.244.1.3   astro-ats-168-playground-010-01-worker   <none>           <none>
```

The Deployment replaced the pod at once, but the new pod has a new name and a new address, `10.244.1.5`. The old address leads nowhere:

```sh
kubectl -n starfleet exec probe -- curl -s -m 5 -o /dev/null -w '%{http_code}\n' http://10.244.1.2
```

```text
000
command terminated with exit code 28
```

`000` means no HTTP answer came back, and exit code 28 is curl's timeout. A client that had saved the old address is now broken. Pods also come and go during every rollout and every scale change, so pod addresses are never a safe thing to depend on.

## A Service gives the pods one address

A Service is an object that gives a group of pods one stable virtual IP address and one name. Clients talk to the Service; the Service forwards each connection to one of its pods. Write this manifest to `scout-service.yaml` in `nano`:

```yaml
apiVersion: v1
kind: Service
metadata:
  name: scout
  namespace: starfleet
spec:
  selector:
    app: scout
  ports:
  - port: 80
    targetPort: 80
```

Three fields do the work:

- `selector`: the labels a pod must have to receive traffic. The `scout` pods carry `app: scout`, from the pod template of the Deployment.
- `port`: the port of the Service itself, the one clients connect to.
- `targetPort`: the port the container listens on. nginx listens on port 80. The two ports may differ; a Service on port 8080 can send to container port 80.

Apply it and look at the Service:

```sh
kubectl apply -f scout-service.yaml
kubectl -n starfleet get service scout
```

```text
NAME    TYPE        CLUSTER-IP     EXTERNAL-IP   PORT(S)   AGE
scout   ClusterIP   10.96.213.10   <none>        80/TCP    14s
```

The Service got the address `10.96.213.10`. It comes from a separate range for Services, not from the pod range, and it stays the same for as long as the Service exists. No pod and no network card owns this address. On every node, kube-proxy programs packet rules so that a connection to `10.96.213.10:80` goes to one of the selected pods.

## EndpointSlices list the pods

How does the Service know which pods are ready to receive traffic? A controller in the control plane watches pods that match the selector and writes their addresses into EndpointSlice objects. kube-proxy reads the EndpointSlices to build its rules:

```sh
kubectl -n starfleet get endpointslices -l kubernetes.io/service-name=scout
```

```text
NAME          ADDRESSTYPE   PORTS   ENDPOINTS               AGE
scout-zr4rn   IPv4          80      10.244.1.3,10.244.1.5   14s
```

Both current pods are listed, with the new address `10.244.1.5`. When a pod is replaced, the controller updates the EndpointSlice, and the Service keeps working. Only pods that are ready appear as serving endpoints, so a pod that is still starting gets no traffic. `kubectl describe` shows the same list in one place:

```sh
kubectl -n starfleet describe service scout
```

```text
Name:                     scout
Namespace:                starfleet
Labels:                   <none>
Annotations:              <none>
Selector:                 app=scout
Type:                     ClusterIP
IP Family Policy:         SingleStack
IP Families:              IPv4
IP:                       10.96.213.10
IPs:                      10.96.213.10
Port:                     <unset>  80/TCP
TargetPort:               80/TCP
Endpoints:                10.244.1.3:80,10.244.1.5:80
Session Affinity:         None
Internal Traffic Policy:  Cluster
Events:                   <none>
```

![Diagram: the probe pod connects to the Service address; kube-proxy rules send each connection to one of the scout pods listed in the EndpointSlice, which the controller keeps up to date from the label selector](images/service-endpoints.svg)

The drawing shows the chain. The selector picks the pods, the EndpointSlice lists them, and kube-proxy turns the Service address into one of those pod addresses for each new connection.

## When the selector matches nothing

The selector is the most common source of trouble. `kubectl create service clusterip scout-typo --tcp=80:80` creates a Service whose selector is `app: scout-typo`, which no pod has. Its EndpointSlice stays empty:

```sh
kubectl -n starfleet get endpointslices -l kubernetes.io/service-name=scout-typo
```

```text
NAME               ADDRESSTYPE   PORTS     ENDPOINTS   AGE
scout-typo-rsddk   IPv4          <unset>   <unset>     0s
```

```sh
kubectl -n starfleet exec probe -- curl -sS -m 5 http://scout-typo
```

```text
curl: (7) Failed to connect to scout-typo:80 after 1 ms: Could not connect to server
```

The Service exists and has an address, but nothing stands behind it. When a Service does not answer, compare its selector with `kubectl get pods --show-labels`, and check that the EndpointSlice lists addresses. Remove the broken Service with `kubectl -n starfleet delete service scout-typo`.

You now have a stable address in front of the `scout` pods. The next part opens that address to traffic from outside the pod network.

## Common pitfalls

> [!WARNING]
> - Never save a pod IP address in a client. Use a Service; pod addresses change on every restart, rollout and scale change.
> - A Service selects pods by label, not by Deployment name. A typo in the selector gives an empty EndpointSlice and refused connections.
> - `port` is what clients use; `targetPort` must match the port the container listens on.
> - You cannot `ping` a Service address. It is a virtual address for TCP and UDP ports, not a real network interface.
