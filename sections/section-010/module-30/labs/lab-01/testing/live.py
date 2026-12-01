# This lab's own checks. check.py runs this file in its own globals, so
# wants(), kubectl(), kubectl_result() and get() are available here.
import base64
import json

TOKEN = 'T0k3n-4815'


def container():
    containers = get('deployment', 'shuttle')['spec']['template']['spec']['containers']
    found = [item for item in containers if item['name'] == 'app']
    assert found, 'The Deployment shuttle must keep its container app'
    return found[0]


def pods():
    items = json.loads(kubectl('-n', NAMESPACE, 'get', 'pods', '-l', 'app=shuttle', '-o', 'json'))['items']
    running = [pod['metadata']['name'] for pod in items
               if not pod['metadata'].get('deletionTimestamp') and pod['status'].get('phase') == 'Running']
    assert running, 'No running pod of shuttle'
    return running


def in_pods(*args):
    """Run a command in every current shuttle pod; return the outputs, or None for a failure."""
    results = []
    for pod in pods():
        result = kubectl_result('-n', NAMESPACE, 'exec', pod, '-c', 'app', '--', *args)
        results.append(result.stdout.strip() if result.returncode == 0 else None)
    return results


if wants('config-map'):
    config = get('configmap', 'shuttle-config')
    assert (config.get('data') or {}).get('MODE') == 'warp', 'The ConfigMap shuttle-config must hold MODE=warp'
    app = container()
    env = [item for item in app.get('env') or [] if item['name'] == 'MODE']
    if env:
        ref = env[0].get('valueFrom', {}).get('configMapKeyRef') or {}
        assert (ref.get('name'), ref.get('key')) == ('shuttle-config', 'MODE'), 'MODE must come from the key MODE of the ConfigMap shuttle-config'
    else:
        assert any((item.get('configMapRef') or {}).get('name') == 'shuttle-config' for item in app.get('envFrom') or []), \
            'The container must read MODE from the ConfigMap shuttle-config'
    assert set(in_pods('printenv', 'MODE')) == {'warp'}, 'The running shuttle pod does not see MODE=warp'
if wants('secret-mounted'):
    secret = get('secret', 'shuttle-token')
    value = (secret.get('data') or {}).get('token', '')
    assert base64.b64decode(value).decode(errors='replace') == TOKEN, 'The Secret shuttle-token must hold the token under the key token'
    pod_spec = get('deployment', 'shuttle')['spec']['template']['spec']
    volumes = {volume['name'] for volume in pod_spec.get('volumes') or []
               if (volume.get('secret') or {}).get('secretName') == 'shuttle-token'}
    assert volumes, 'The Deployment shuttle needs a volume from the Secret shuttle-token'
    assert any(mount['name'] in volumes and mount['mountPath'].rstrip('/') == '/etc/shuttle' and not mount.get('subPath')
               for mount in container().get('volumeMounts') or []), 'Mount the Secret volume at /etc/shuttle'
    assert set(in_pods('cat', '/etc/shuttle/token')) == {TOKEN}, 'The running shuttle pod cannot read the token from /etc/shuttle/token'
if wants('token-not-in-env'):
    app = container()
    assert not any(item['name'] == 'TOKEN' for item in app.get('env') or []), 'The container app still sets TOKEN under env'
    assert not any(item.get('secretRef') for item in app.get('envFrom') or []), 'The container app must not import the Secret with envFrom'
    assert set(in_pods('printenv', 'TOKEN')) == {None}, 'The running shuttle pod still has a TOKEN environment variable'
