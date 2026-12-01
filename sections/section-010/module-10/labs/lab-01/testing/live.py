# This lab's own checks. check.py runs this file in its own globals, so
# wants(), kubectl(), kubectl_result(), get() and command() are available here.
import json
import re

WELCOME = 'Welcome to nginx!'


def fetch(url):
    """GET url from the probe pod; return the body, or '' when it fails."""
    result = kubectl_result('-n', NAMESPACE, 'exec', 'probe', '--', 'curl', '-s', '-m', '5', url)
    return result.stdout if result.returncode == 0 else ''


def selects_scout(service):
    spec = service['spec']
    assert spec.get('selector') == {'app': 'scout'}, f"The Service {service['metadata']['name']} must select exactly app: scout"
    ports = spec.get('ports', [])
    assert any(port.get('port') == 80 and port.get('targetPort') in (80, '80') for port in ports), \
        f"The Service {service['metadata']['name']} must listen on port 80 and send to container port 80"


if wants('scout-service'):
    service = get('service', 'scout')
    assert service['spec'].get('type') == 'ClusterIP', 'The Service scout must be of type ClusterIP'
    selects_scout(service)
    slices = json.loads(kubectl('-n', NAMESPACE, 'get', 'endpointslices', '-l', 'kubernetes.io/service-name=scout', '-o', 'json'))['items']
    ready = {address for item in slices for endpoint in item.get('endpoints') or []
             if endpoint.get('conditions', {}).get('ready') for address in endpoint['addresses']}
    pods = json.loads(kubectl('-n', NAMESPACE, 'get', 'pods', '-l', 'app=scout', '-o', 'json'))['items']
    assert {pod['status'].get('podIP') for pod in pods} <= ready and len(ready) >= 2, 'The Service scout must list both scout pods as ready endpoints'
    assert WELCOME in fetch('http://scout'), 'The probe pod cannot reach http://scout'
if wants('bridge-upstream'):
    config = get('configmap', 'bridge-config')
    upstream = (config.get('data') or {}).get('upstream', '').strip()
    assert upstream, 'The ConfigMap bridge-config needs the key upstream'
    names = {'scout', f'scout.{NAMESPACE}', f'scout.{NAMESPACE}.svc', f'scout.{NAMESPACE}.svc.cluster.local'}
    match = re.fullmatch(r'(?:http://)?([a-z0-9.-]+?)\.?(?::80)?/?', upstream)
    assert match and match.group(1) in names, 'upstream must be a DNS name of the Service scout, such as scout or scout.<namespace>.svc.cluster.local'
    url = upstream if upstream.startswith('http://') else 'http://' + upstream
    assert WELCOME in fetch(url), f'The probe pod cannot reach {url}'
if wants('scout-nodeport'):
    service = get('service', 'scout-nodeport')
    assert service['spec'].get('type') == 'NodePort', 'The Service scout-nodeport must be of type NodePort'
    selects_scout(service)
    assert any(port.get('nodePort') == 30080 for port in service['spec']['ports']), 'The Service scout-nodeport must use node port 30080'
    nodes = json.loads(kubectl('get', 'nodes', '-o', 'json'))['items']
    for node in nodes:
        address = next(item['address'] for item in node['status']['addresses'] if item['type'] == 'InternalIP')
        assert WELCOME in fetch(f'http://{address}:30080'), f"Port 30080 on node {node['metadata']['name']} does not reach scout"
