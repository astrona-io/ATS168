#!/usr/bin/env bash
set -euo pipefail
context="${ASTRONA_KUBE_CONTEXT:-kind-astro-ats-168-lab-010-03-01}"
if [[ "$(kubectl config current-context)" != "$context" ]]; then
  printf 'Refusing to operate on another Kubernetes context\n' >&2
  exit 1
fi
solution_directory="$(cd "$(dirname "$0")" && pwd)"
kubectl -n starfleet-168-010-03-01 create configmap shuttle-config --from-literal=MODE=warp --dry-run=client -o yaml | kubectl apply -f -
kubectl -n starfleet-168-010-03-01 create secret generic shuttle-token --from-literal=token=T0k3n-4815 --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -f "$solution_directory/shuttle.yaml"
kubectl -n starfleet-168-010-03-01 rollout status deployment/shuttle --timeout=180s
