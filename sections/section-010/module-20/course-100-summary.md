# Summary

HTTP requests carry a host name and a path, so one layer-7 router can send the traffic of many applications through one address. The Services behind it stay ClusterIP. Kubernetes describes the routing rules as objects, and a controller programs a proxy from them.

Ingress is the older API: one object lists host and path rules to Services. It needs an Ingress controller, chosen with an IngressClass, and features beyond host and path live in controller-specific annotations. The Ingress API is frozen; new features go into the Gateway API.

The Gateway API splits the job by role. A GatewayClass, cluster-scoped and created by the infrastructure provider, names the controller. A Gateway, created by the cluster operator, defines listeners: protocol, port and optionally host names and certificates. HTTPRoutes, owned by the application teams, attach to a Gateway with `parentRefs`, and each rule sends matching requests to `backendRefs`, a Service name and its port. Envoy Gateway starts one Envoy proxy with a Service for each Gateway. The route status shows `Accepted` and `ResolvedRefs`; a missing Service gives `ResolvedRefs False` with `BackendNotFound`.

Key facts to remember:

- One HTTP entry point replaces one load balancer per application.
- An Ingress or a Gateway needs an installed controller.
- GatewayClass (provider), Gateway (operator), HTTPRoute (application team).
- `PathPrefix` `/bridge` matches `/bridge` and everything below it.
- Read `Accepted` and `ResolvedRefs` in the route status when traffic does not arrive.

<!-- astrona:playground:destroy -->
