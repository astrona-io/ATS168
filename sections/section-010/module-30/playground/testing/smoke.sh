#!/usr/bin/env bash
set -euo pipefail
context="kind-astro-ats-168-playground-010-03"
if [[ "$(kubectl config current-context)" != "$context" ]]; then
  printf 'Refusing to operate on another Kubernetes context\n' >&2
  exit 1
fi
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
# grep -q quits at the first match; with pipefail that can kill the writer (SIGPIPE).
has() { grep "$@" >/dev/null; }
N="-n starfleet"
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
in_shuttle() { kubectl $N exec deploy/shuttle -- "$@"; }
roll() { kubectl apply -f "$1" >/dev/null && kubectl $N rollout status deployment/shuttle --timeout=180s >/dev/null; }
cat > "$work/env.yaml" <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: shuttle
  namespace: starfleet
spec:
  replicas: 1
  selector:
    matchLabels:
      app: shuttle
  template:
    metadata:
      labels:
        app: shuttle
    spec:
      terminationGracePeriodSeconds: 2
      containers:
      - name: app
        image: docker.io/library/busybox:1.37.0
        command: ["sh", "-c", "while true; do sleep 3600; done"]
        env:
        - name: MODE
          valueFrom:
            configMapKeyRef:
              name: shuttle-config
              key: MODE
EOF
cat > "$work/envfrom.yaml" <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: shuttle
  namespace: starfleet
spec:
  replicas: 1
  selector:
    matchLabels:
      app: shuttle
  template:
    metadata:
      labels:
        app: shuttle
    spec:
      terminationGracePeriodSeconds: 2
      containers:
      - name: app
        image: docker.io/library/busybox:1.37.0
        command: ["sh", "-c", "while true; do sleep 3600; done"]
        envFrom:
        - configMapRef:
            name: shuttle-config
EOF
cat > "$work/secret-env.yaml" <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: shuttle
  namespace: starfleet
spec:
  replicas: 1
  selector:
    matchLabels:
      app: shuttle
  template:
    metadata:
      labels:
        app: shuttle
    spec:
      terminationGracePeriodSeconds: 2
      containers:
      - name: app
        image: docker.io/library/busybox:1.37.0
        command: ["sh", "-c", "while true; do sleep 3600; done"]
        envFrom:
        - configMapRef:
            name: shuttle-config
        env:
        - name: TOKEN
          valueFrom:
            secretKeyRef:
              name: shuttle-token
              key: token
EOF
cat > "$work/files.yaml" <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: shuttle
  namespace: starfleet
spec:
  replicas: 1
  selector:
    matchLabels:
      app: shuttle
  template:
    metadata:
      labels:
        app: shuttle
    spec:
      terminationGracePeriodSeconds: 2
      containers:
      - name: app
        image: docker.io/library/busybox:1.37.0
        command: ["sh", "-c", "while true; do sleep 3600; done"]
        envFrom:
        - configMapRef:
            name: shuttle-config
        volumeMounts:
        - name: config
          mountPath: /etc/shuttle/config
        - name: secret
          mountPath: /etc/shuttle/secret
          readOnly: true
      volumes:
      - name: config
        configMap:
          name: shuttle-config
      - name: secret
        secret:
          secretName: shuttle-token
          defaultMode: 0400
EOF
cat > "$work/start.yaml" <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: shuttle
  namespace: starfleet
spec:
  replicas: 1
  selector:
    matchLabels:
      app: shuttle
  template:
    metadata:
      labels:
        app: shuttle
    spec:
      terminationGracePeriodSeconds: 2
      containers:
      - name: app
        image: docker.io/library/busybox:1.37.0
        command: ["sh", "-c", "while true; do sleep 3600; done"]
        env:
        - name: MODE
          value: cruise
EOF
[ "$(in_shuttle printenv MODE)" = cruise ] || fail 'starting MODE'
kubectl $N create configmap shuttle-config --from-literal=MODE=warp --from-literal=SPEED=9
[ "$(kubectl $N get configmap shuttle-config -o jsonpath='{.data.SPEED}')" = 9 ] || fail 'configmap data'
roll "$work/env.yaml"
[ "$(in_shuttle printenv MODE)" = warp ] || fail 'env from configMapKeyRef'
! in_shuttle printenv SPEED >/dev/null || fail 'env takes only listed keys'
roll "$work/envfrom.yaml"
[ "$(in_shuttle printenv SPEED)" = 9 ] || fail 'envFrom imports every key'
kubectl $N patch configmap shuttle-config --type merge -p '{"data":{"MODE":"impulse"}}'
[ "$(in_shuttle printenv MODE)" = warp ] || fail 'running container keeps old env'
kubectl $N rollout restart deployment/shuttle
kubectl $N rollout status deployment/shuttle --timeout=180s
[ "$(in_shuttle printenv MODE)" = impulse ] || fail 'restart picks up change'
kubectl $N run typo --image=docker.io/library/busybox:1.37.0 --restart=Never --overrides='{"spec":{"containers":[{"name":"typo","image":"docker.io/library/busybox:1.37.0","command":["sleep","3600"],"envFrom":[{"configMapRef":{"name":"shuttle-cfg"}}]}]}}'
for attempt in $(seq 1 30); do [ "$(kubectl $N get pod typo -o jsonpath='{.status.containerStatuses[0].state.waiting.reason}')" = CreateContainerConfigError ] && break; sleep 2; done
[ "$(kubectl $N get pod typo -o jsonpath='{.status.containerStatuses[0].state.waiting.reason}')" = CreateContainerConfigError ] || fail 'missing configmap error'
kubectl $N delete pod typo --now
kubectl $N create secret generic shuttle-token --from-literal=token=T0k3n-4815
[ "$(kubectl $N get secret shuttle-token -o jsonpath='{.data.token}')" = "$(printf %s T0k3n-4815 | base64)" ] || fail 'base64 value'
[ "$(kubectl $N get secret shuttle-token -o jsonpath='{.data.token}' | base64 -d)" = T0k3n-4815 ] || fail 'decode'
roll "$work/secret-env.yaml"
[ "$(in_shuttle printenv TOKEN)" = T0k3n-4815 ] || fail 'secret env'
roll "$work/files.yaml"
[ "$(in_shuttle cat /etc/shuttle/config/MODE)" = impulse ] || fail 'mounted configmap'
[ "$(in_shuttle cat /etc/shuttle/secret/token)" = T0k3n-4815 ] || fail 'mounted secret'
in_shuttle ls -lL /etc/shuttle/secret | has -- '-r--------' || fail 'defaultMode 0400'
! in_shuttle printenv TOKEN >/dev/null || fail 'token left env'
kubectl $N patch configmap shuttle-config --type merge -p '{"data":{"MODE":"warp"}}'
for attempt in $(seq 1 60); do [ "$(in_shuttle cat /etc/shuttle/config/MODE)" = warp ] && break; sleep 3; done
[ "$(in_shuttle cat /etc/shuttle/config/MODE)" = warp ] || fail 'mounted file updates'
[ "$(in_shuttle printenv MODE)" = impulse ] || fail 'env stays old'
kubectl $N create configmap shuttle-release --from-literal=VERSION=1.0 --dry-run=client -o json | python3 -c 'import json,sys; d=json.load(sys.stdin); d["immutable"]=True; print(json.dumps(d))' | kubectl apply -f -
grep -q 'field is immutable' <<<"$(kubectl $N patch configmap shuttle-release --type merge -p '{"data":{"VERSION":"1.1"}}' 2>&1)" || fail 'immutable'
kubectl $N delete configmap shuttle-release shuttle-config
kubectl $N delete secret shuttle-token
roll "$work/start.yaml"
echo 'PASS: smoke'
