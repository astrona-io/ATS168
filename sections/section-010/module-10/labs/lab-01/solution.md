# Expose A Deployment And Reach It By Name — Solution

You solve this lab with `nano`, `kubectl apply` and `kubectl create configmap`. Keep `astrona submit --watch` running in a second terminal: it grades the lab again and again while you work and records nothing. Each check passes as you finish its task.

## Step 1: look at the starting state

```sh
kubectl -n starfleet-168-010-01-01 get pods -o wide --show-labels
kubectl -n starfleet-168-010-01-01 get services
```

Two `scout` pods carry `app=scout`, and no Service exists yet.

## Step 2: create the ClusterIP Service (check `scout-service`)

Write `scout-service.yaml` in `nano`:

```yaml
apiVersion: v1
kind: Service
metadata:
  name: scout
  namespace: starfleet-168-010-01-01
spec:
  selector:
    app: scout
  ports:
  - port: 80
    targetPort: 80
```

Apply it and check that both pods are listed as endpoints:

```sh
kubectl apply -f scout-service.yaml
kubectl -n starfleet-168-010-01-01 get endpointslices -l kubernetes.io/service-name=scout
kubectl -n starfleet-168-010-01-01 exec probe -- curl -s http://scout | grep '<title>'
```

The EndpointSlice lists two addresses, and `curl` prints `<title>Welcome to nginx!</title>`.

## Step 3: store the name in a ConfigMap (check `bridge-upstream`)

Use the full DNS name of the Service, which works from every namespace:

```sh
kubectl -n starfleet-168-010-01-01 create configmap bridge-config --from-literal=upstream=http://scout.starfleet-168-010-01-01.svc.cluster.local
kubectl -n starfleet-168-010-01-01 exec probe -- curl -s http://scout.starfleet-168-010-01-01.svc.cluster.local | grep '<title>'
```

## Step 4: open the node port (check `scout-nodeport`)

Write `scout-nodeport.yaml`:

```yaml
apiVersion: v1
kind: Service
metadata:
  name: scout-nodeport
  namespace: starfleet-168-010-01-01
spec:
  type: NodePort
  selector:
    app: scout
  ports:
  - port: 80
    targetPort: 80
    nodePort: 30080
```

Apply it and request the port on a node address:

```sh
kubectl apply -f scout-nodeport.yaml
kubectl get nodes -o wide
kubectl -n starfleet-168-010-01-01 exec probe -- curl -s -o /dev/null -w '%{http_code}\n' http://<node-internal-ip>:30080
```

`curl` prints `200` for the address of either node.

## Check your work

```sh
astrona submit
```

Every check passes.
