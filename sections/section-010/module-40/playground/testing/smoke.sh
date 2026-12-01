#!/usr/bin/env bash
set -euo pipefail
context="kind-astro-ats-168-playground-010-04"
if [[ "$(kubectl config current-context)" != "$context" ]]; then
  printf 'Refusing to operate on another Kubernetes context\n' >&2
  exit 1
fi
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
N="-n starfleet"
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
in_logbook() { kubectl $N exec deploy/logbook -- "$@"; }
roll() { kubectl apply -f "$1" >/dev/null && kubectl $N rollout status deployment/logbook --timeout=180s >/dev/null; }
replace() { kubectl $N delete pod -l app=logbook --wait=true >/dev/null && kubectl $N rollout status deployment/logbook --timeout=180s >/dev/null; }
cat > "$work/start.yaml" <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: logbook
  namespace: starfleet
spec:
  replicas: 1
  selector:
    matchLabels:
      app: logbook
  template:
    metadata:
      labels:
        app: logbook
    spec:
      terminationGracePeriodSeconds: 2
      containers:
      - name: app
        image: docker.io/library/busybox:1.37.0
        command: ["sh", "-c", "trap 'exit 0' TERM; while true; do sleep 1; done"]
EOF
cat > "$work/empty.yaml" <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: logbook
  namespace: starfleet
spec:
  replicas: 1
  selector:
    matchLabels:
      app: logbook
  template:
    metadata:
      labels:
        app: logbook
    spec:
      terminationGracePeriodSeconds: 2
      containers:
      - name: app
        image: docker.io/library/busybox:1.37.0
        command: ["sh", "-c", "trap 'exit 0' TERM; while true; do sleep 1; done"]
        volumeMounts:
        - name: data
          mountPath: /data
      volumes:
      - name: data
        emptyDir: {}
EOF
cat > "$work/claim.yaml" <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: logbook
  namespace: starfleet
spec:
  replicas: 1
  selector:
    matchLabels:
      app: logbook
  template:
    metadata:
      labels:
        app: logbook
    spec:
      terminationGracePeriodSeconds: 2
      containers:
      - name: app
        image: docker.io/library/busybox:1.37.0
        command: ["sh", "-c", "trap 'exit 0' TERM; while true; do sleep 1; done"]
        volumeMounts:
        - name: data
          mountPath: /data
      volumes:
      - name: data
        persistentVolumeClaim:
          claimName: logbook
EOF
cat > "$work/pvc.yaml" <<'EOF'
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: logbook
  namespace: starfleet
spec:
  accessModes:
  - ReadWriteOnce
  storageClassName: standard
  resources:
    requests:
      storage: 1Gi
EOF
in_logbook sh -c 'echo stardate 4815 > /captain.log'
[ "$(in_logbook cat /captain.log)" = 'stardate 4815' ] || fail 'write container filesystem'
replace
! in_logbook cat /captain.log 2>/dev/null || fail 'container filesystem survived pod'
roll "$work/empty.yaml"
in_logbook sh -c 'echo stardate 4815 > /data/captain.log'
in_logbook kill 1 || true
for attempt in $(seq 1 30); do [ "$(kubectl $N get pods -l app=logbook -o jsonpath='{.items[0].status.containerStatuses[0].restartCount}')" = 1 ] && break; sleep 2; done
kubectl $N wait --for=condition=Ready pod -l app=logbook --timeout=60s >/dev/null
[ "$(in_logbook cat /data/captain.log)" = 'stardate 4815' ] || fail 'emptyDir survives container restart'
replace
[ -z "$(in_logbook ls /data)" ] || fail 'emptyDir empty after pod delete'
grep -q 'standard (default).*rancher.io/local-path.*Delete.*WaitForFirstConsumer' <<<"$(kubectl get storageclass)" || fail 'storage class'
kubectl apply -f "$work/pvc.yaml" >/dev/null
sleep 3
[ "$(kubectl $N get pvc logbook -o jsonpath='{.status.phase}')" = Pending ] || fail 'claim pending'
grep -q WaitForFirstConsumer <<<"$(kubectl $N describe pvc logbook)" || fail 'wait event'
roll "$work/claim.yaml"
[ "$(kubectl $N get pvc logbook -o jsonpath='{.status.phase}')" = Bound ] || fail 'claim bound'
pv=$(kubectl $N get pvc logbook -o jsonpath='{.spec.volumeName}')
[ "$(kubectl get pv "$pv" -o jsonpath='{.spec.persistentVolumeReclaimPolicy}')" = Delete ] || fail 'reclaim policy'
grep -q /var/local-path-provisioner <<<"$(kubectl get pv "$pv" -o jsonpath='{.spec.hostPath.path}')" || fail 'hostPath'
in_logbook sh -c 'echo stardate 4815 >> /data/captain.log'
replace
[ "$(in_logbook cat /data/captain.log)" = 'stardate 4815' ] || fail 'claim survives pod'
kubectl $N delete pvc logbook --wait=false >/dev/null
sleep 2
[ -n "$(kubectl $N get pvc logbook -o jsonpath='{.metadata.deletionTimestamp}')" ] || fail 'claim terminating'
grep -q 'pvc-protection' <<<"$(kubectl $N get pvc logbook -o jsonpath='{.metadata.finalizers}')" || fail 'finalizer'
roll "$work/start.yaml"
kubectl $N wait --for=delete pvc/logbook --timeout=120s
kubectl wait --for=delete pv/"$pv" --timeout=120s
echo 'PASS: smoke'
