#!/usr/bin/env bash
set -euo pipefail
context="kind-astro-ats-168-playground-010-02"
if [[ "$(kubectl config current-context)" != "$context" ]]; then
  printf 'Refusing to operate on another Kubernetes context\n' >&2
  exit 1
fi
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
N="-n starfleet"
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
cat > "$work/ingress.yaml" <<'EOF'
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
EOF
cat > "$work/gateway.yaml" <<'EOF'
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: edge
  namespace: starfleet
spec:
  gatewayClassName: eg
  listeners:
  - name: http
    protocol: HTTP
    port: 80
EOF
cat > "$work/route.yaml" <<'EOF'
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: fleet
  namespace: starfleet
spec:
  parentRefs:
  - name: edge
  rules:
  - matches:
    - path:
        type: PathPrefix
        value: /bridge
    backendRefs:
    - name: bridge
      port: 80
  - matches:
    - path:
        type: PathPrefix
        value: /scout
    backendRefs:
    - name: scout
      port: 80
EOF
kubectl apply -f "$work/ingress.yaml"
[ -z "$(kubectl $N get ingress fleet -o jsonpath='{.status.loadBalancer.ingress}')" ] || fail 'ingress without controller has no address'
[ -z "$(kubectl get ingressclass -o name)" ] || fail 'no ingress class'
kubectl $N delete ingress fleet
grep -q HTTPRoute <<<"$(kubectl api-resources --api-group=gateway.networking.k8s.io)" || fail 'gateway api resources'
[ "$(kubectl get gatewayclass eg -o jsonpath='{.status.conditions[?(@.type=="Accepted")].status}')" = True ] || fail 'class accepted'
kubectl apply -f "$work/gateway.yaml"
kubectl $N wait --for=condition=Programmed gateway/edge --timeout=180s
edge=$(kubectl -n envoy-gateway-system get service -l gateway.envoyproxy.io/owning-gateway-name=edge,gateway.envoyproxy.io/owning-gateway-namespace=starfleet -o jsonpath='{.items[0].metadata.name}')
code() { kubectl $N exec probe -- curl -s -m 5 -o /dev/null -w '%{http_code}' "http://$edge.envoy-gateway-system$1"; }
body() { kubectl $N exec probe -- curl -s -m 5 "http://$edge.envoy-gateway-system$1"; }
until_is() { for attempt in $(seq 1 30); do [ "$($1 "$2" 2>/dev/null)" = "$3" ] && return 0; sleep 2; done; return 1; }
until_is code /bridge/ 404 || fail 'no route gives 404'
kubectl apply -f "$work/route.yaml"
until_is body /bridge/ bridge-ok || fail 'bridge path'
until_is body /scout/ scout-ok || fail 'scout path'
[ "$(code /)" = 404 ] || fail 'root gives 404'
[ "$(code /bridge)" = 301 ] || fail 'nginx redirects /bridge'
[ "$(kubectl $N get gateway edge -o jsonpath='{.status.listeners[0].attachedRoutes}')" = 1 ] || fail 'attached routes'
kubectl $N patch httproute fleet --type=json -p='[{"op":"replace","path":"/spec/rules/1/backendRefs/0/name","value":"scuot"}]'
until_is code /scout/ 500 || fail 'missing backend gives 500'
grep -q BackendNotFound <<<"$(kubectl $N get httproute fleet -o jsonpath='{.status.parents[0].conditions[?(@.type=="ResolvedRefs")].reason}')" || fail 'BackendNotFound'
kubectl delete -f "$work/route.yaml" -f "$work/gateway.yaml"
echo 'PASS: smoke'
