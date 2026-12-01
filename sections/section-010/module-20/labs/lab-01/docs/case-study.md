# Starting Environment

Envoy Gateway runs in the namespace `envoy-gateway-system`, and the GatewayClass `eg` points at it. The namespace `starfleet-168-010-02-01` has the Gateway `edge` with one HTTP listener on port 80, already programmed. Its Envoy proxy runs behind a ClusterIP Service in `envoy-gateway-system`, labelled `gateway.envoyproxy.io/owning-gateway-name=edge`.

The Deployments `bridge` and `scout` run behind ClusterIP Services of the same names on port 80. `bridge` answers `bridge-ok` on `/bridge/`, and `scout` answers `scout-ok` on `/scout/`. The pod `probe` has `curl`. No route exists yet, so the gateway answers every request with `404`.
