# This lab's own checks. check.py runs this file in its own globals, so
# wants(), kubectl(), kubectl_result() and get() are available here.
import json

CONTROLLER = 'gateway.envoyproxy.io/gatewayclass-controller'


def proxy_service():
    labels = f'gateway.envoyproxy.io/owning-gateway-name=edge,gateway.envoyproxy.io/owning-gateway-namespace={NAMESPACE}'
    items = json.loads(kubectl('-n', 'envoy-gateway-system', 'get', 'service', '-l', labels, '-o', 'json'))['items']
    assert items, 'The Envoy proxy Service of the Gateway edge is missing'
    return items[0]['metadata']['name']


def through_gateway(path):
    url = f'http://{proxy_service()}.envoy-gateway-system{path}'
    result = kubectl_result('-n', NAMESPACE, 'exec', 'probe', '--', 'curl', '-s', '-m', '5', url)
    return result.stdout.strip() if result.returncode == 0 else ''


gateway = get('gateway', 'edge')
assert any(condition['type'] == 'Programmed' and condition['status'] == 'True'
           for condition in gateway.get('status', {}).get('conditions', [])), 'The Gateway edge must stay programmed'

if wants('route-accepted'):
    route = get('httproute', 'fleet')
    parents = [parent for parent in route.get('status', {}).get('parents', [])
               if parent.get('parentRef', {}).get('name') == 'edge' and parent.get('controllerName') == CONTROLLER]
    assert parents, 'The HTTPRoute fleet must name the Gateway edge in parentRefs'
    conditions = {condition['type']: condition['status'] for condition in parents[0].get('conditions', [])}
    assert conditions.get('Accepted') == 'True', 'The Gateway edge has not accepted the HTTPRoute fleet'
    assert conditions.get('ResolvedRefs') == 'True', 'A backendRef of the HTTPRoute fleet names a Service or port that does not exist'
if wants('bridge-path'):
    assert through_gateway('/bridge/') == 'bridge-ok', 'A request for /bridge/ through the Gateway edge does not reach the Service bridge'
if wants('scout-path'):
    assert through_gateway('/scout/') == 'scout-ok', 'A request for /scout/ through the Gateway edge does not reach the Service scout'
