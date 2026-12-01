#!/usr/bin/env bash
set -euo pipefail
context="${ASTRONA_KUBE_CONTEXT:-kind-astro-ats-168-lab-010-02-01}"
if [[ "$(kubectl config current-context)" != "$context" ]]; then
  printf 'Refusing to operate on another Kubernetes context\n' >&2
  exit 1
fi
lab_directory="$(cd "$(dirname "$0")/.." && pwd)"
kubectl wait --for=condition=Ready nodes --all --timeout=180s
bash "$lab_directory/bootstrap/install-gateway.sh"
kubectl apply -f "$lab_directory/bootstrap/manifests/start.yaml"
kubectl -n starfleet-168-010-02-01 rollout status deployment/bridge --timeout=180s
kubectl -n starfleet-168-010-02-01 rollout status deployment/scout --timeout=180s
kubectl -n starfleet-168-010-02-01 wait --for=condition=Ready pod/probe --timeout=180s
kubectl -n starfleet-168-010-02-01 wait --for=condition=Programmed gateway/edge --timeout=300s
kubectl -n envoy-gateway-system wait --for=condition=Available deployment -l gateway.envoyproxy.io/owning-gateway-name=edge,gateway.envoyproxy.io/owning-gateway-namespace=starfleet-168-010-02-01 --timeout=300s
