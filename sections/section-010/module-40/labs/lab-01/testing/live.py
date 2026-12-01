# This lab's own checks. check.py runs this file in its own globals, so
# wants(), kubectl(), kubectl_result() and get() are available here.
import json


def pod_spec():
    return get('deployment', 'logbook')['spec']['template']['spec']


def container():
    found = [item for item in pod_spec()['containers'] if item['name'] == 'app']
    assert found, 'The Deployment logbook must keep its container app'
    return found[0]


def claim_at_data():
    claims = {volume['name'] for volume in pod_spec().get('volumes') or []
              if (volume.get('persistentVolumeClaim') or {}).get('claimName') == 'logbook'}
    return any(mount['name'] in claims and mount['mountPath'].rstrip('/') == '/data' and not mount.get('subPath')
               for mount in container().get('volumeMounts') or [])


def pods():
    items = json.loads(kubectl('-n', NAMESPACE, 'get', 'pods', '-l', 'app=logbook', '-o', 'json'))['items']
    running = [pod['metadata']['name'] for pod in items
               if not pod['metadata'].get('deletionTimestamp') and pod['status'].get('phase') == 'Running']
    assert running, 'No running pod of logbook'
    return running


def read(pod, path):
    result = kubectl_result('-n', NAMESPACE, 'exec', pod, '-c', 'app', '--', 'cat', path)
    return result.stdout if result.returncode == 0 else None


if wants('claim-bound'):
    claim = get('pvc', 'logbook')
    spec = claim['spec']
    assert spec.get('storageClassName') == 'standard', 'The claim logbook must use the StorageClass standard'
    assert spec.get('accessModes') == ['ReadWriteOnce'], 'The claim logbook must ask for ReadWriteOnce'
    assert spec.get('resources', {}).get('requests', {}).get('storage') == '1Gi', 'The claim logbook must request 1Gi'
    assert claim.get('status', {}).get('phase') == 'Bound' and spec.get('volumeName'), \
        'The claim logbook is not Bound yet; a running pod must use it'
if wants('mounted'):
    assert claim_at_data(), 'Mount the claim logbook into the container app at /data'
    assert not any('emptyDir' in volume for volume in pod_spec().get('volumes') or []), \
        'The Deployment logbook still has an emptyDir volume'
if wants('log-kept'):
    assert claim_at_data(), 'The log is not on the claim: mount the claim logbook at /data'
    for pod in pods():
        assert 'stardate 4815' in (read(pod, '/data/captain.log') or ''), \
            f'The pod {pod} cannot read stardate 4815 from /data/captain.log'
        boots = (read(pod, '/data/boot.log') or '').split()
        assert pod in boots, f'The pod {pod} does not see its own start in /data/boot.log'
        assert set(boots) - {pod}, \
            'Only the current pod has started on this volume; delete the pod so a new one starts'
