# Route Two Paths To Two Services

The namespace `starfleet-168-010-02-01` has the Gateway `edge` (class `eg`, HTTP on port 80), the Services `bridge` and `scout` on port 80, and the pod `probe` with `curl`. The gateway answers every request with `404`.

1. Create an HTTPRoute `fleet` in `starfleet-168-010-02-01` that is attached to the Gateway `edge`.
2. Send requests whose path starts with `/bridge` to the Service `bridge`.
3. Send requests whose path starts with `/scout` to the Service `scout`.

You are done when `astrona submit --watch` shows every check passing. Do not change the Gateway `edge`, the Services or the Deployments.
