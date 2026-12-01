#!/usr/bin/env bash
set -euo pipefail
context="kind-astro-ats-168-playground-010-02"
if [[ "$(kubectl config current-context)" != "$context" ]]; then
  printf 'Refusing to operate on another Kubernetes context\n' >&2
  exit 1
fi
lab_directory="$(cd "$(dirname "$0")/.." && pwd)"
kubectl wait --for=condition=Ready nodes --all --timeout=180s
bash "$lab_directory/bootstrap/install-gateway.sh"
kubectl apply -f "$lab_directory/bootstrap/manifests/start.yaml"
kubectl wait --for=condition=Accepted gatewayclass/eg --timeout=120s
kubectl -n starfleet rollout status deployment/bridge --timeout=180s
kubectl -n starfleet rollout status deployment/scout --timeout=180s
kubectl -n starfleet wait --for=condition=Ready pod/probe --timeout=180s
