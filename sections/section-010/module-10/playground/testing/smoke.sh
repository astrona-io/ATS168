#!/usr/bin/env bash
set -euo pipefail
context="kind-astro-ats-168-playground-010-01"
if [[ "$(kubectl config current-context)" != "$context" ]]; then
  printf 'Refusing to operate on another Kubernetes context\n' >&2
  exit 1
fi
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
# grep -q quits at the first match; with pipefail that can kill the writer (SIGPIPE).
has() { grep "$@" >/dev/null; }
N="-n starfleet"
work=$(mktemp -d); trap 'rm -rf "$work"; kubectl delete namespace harbor --ignore-not-found --wait=false >/dev/null' EXIT
cat > "$work/services.yaml" <<'EOF'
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
---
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
---
apiVersion: v1
kind: Service
metadata:
  name: scout-lb
  namespace: starfleet
spec:
  type: LoadBalancer
  selector:
    app: scout
  ports:
  - port: 80
    targetPort: 80
EOF
first=$(kubectl $N get pods -l app=scout -o jsonpath='{.items[0].status.podIP}')
kubectl $N exec probe -- curl -s -m 5 "http://$first" | has 'Welcome to nginx' || fail 'pod IP answers'
kubectl apply -f "$work/services.yaml"
for attempt in $(seq 1 30); do
  [ "$(kubectl $N get endpointslices -l kubernetes.io/service-name=scout -o jsonpath='{range .items[*].endpoints[*]}{.addresses[0]} {end}' | wc -w | tr -d ' ')" = 2 ] && break
  sleep 2
done
kubectl $N describe service scout | has 'Endpoints:.*:80,' || fail 'two endpoints'
answers() { for attempt in $(seq 1 20); do kubectl "$@" 2>/dev/null | has 'Welcome to nginx' && return 0; sleep 2; done; return 1; }
answers $N exec probe -- curl -s -m 5 http://scout || fail 'short name'
kubectl $N exec probe -- nslookup scout.starfleet.svc.cluster.local | has "$(kubectl $N get service scout -o jsonpath='{.spec.clusterIP}')" || fail 'full name resolves'
kubectl $N exec probe -- cat /etc/resolv.conf | has 'search starfleet.svc.cluster.local' || fail 'search list'
for ip in $(kubectl get nodes -o jsonpath='{.items[*].status.addresses[?(@.type=="InternalIP")].address}'); do
  answers $N exec probe -- curl -s -m 5 "http://$ip:30080" || fail "node port on $ip"
done
[ "$(kubectl $N get service scout-lb -o jsonpath='{.spec.type}')" = LoadBalancer ] || fail 'load balancer type'
kubectl $N create service clusterip scout-typo --tcp=80:80
kubectl $N exec probe -- curl -s -m 5 http://scout-typo >/dev/null 2>&1 && fail 'typo selector must not answer'
kubectl create namespace harbor
kubectl -n harbor run caller --image=docker.io/curlimages/curl:8.22.0 --command -- sleep infinity
kubectl -n harbor wait --for=condition=Ready pod/caller --timeout=120s
kubectl -n harbor exec caller -- curl -s -m 5 http://scout >/dev/null 2>&1 && fail 'short name from another namespace'
answers -n harbor exec caller -- curl -s -m 5 http://scout.starfleet || fail 'name with namespace'
kubectl $N delete service scout-typo scout-lb
kubectl delete -f "$work/services.yaml" --ignore-not-found
echo 'PASS: smoke'
