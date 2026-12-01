#!/usr/bin/env bash
set -euo pipefail
context="${ASTRONA_KUBE_CONTEXT:-kind-astro-ats-168-lab-010-04-01}"
if [[ "$(kubectl config current-context)" != "$context" ]]; then
  printf 'Refusing to operate on another Kubernetes context\n' >&2
  exit 1
fi
solution_directory="$(cd "$(dirname "$0")" && pwd)"
kubectl apply -f "$solution_directory/pvc.yaml"
kubectl apply -f "$solution_directory/logbook.yaml"
kubectl -n starfleet-168-010-04-01 rollout status deployment/logbook --timeout=180s
kubectl -n starfleet-168-010-04-01 exec deploy/logbook -c app -- sh -c 'echo stardate 4815 >> /data/captain.log'
kubectl -n starfleet-168-010-04-01 delete pod -l app=logbook --wait=true
kubectl -n starfleet-168-010-04-01 rollout status deployment/logbook --timeout=180s
