# Configure An App From A ConfigMap And A Secret

The Deployment `shuttle` in `starfleet-168-010-03-01` sets `MODE=cruise` and `TOKEN=T0k3n-4815` directly as environment variables of its container `app`.

1. Create a ConfigMap `shuttle-config` with the key `MODE` set to `warp`. The container must read its `MODE` variable from it.
2. Create a Secret `shuttle-token` with the key `token` set to `T0k3n-4815`. Mount it into the container at `/etc/shuttle`, so the token is in the file `/etc/shuttle/token`.
3. Remove the `TOKEN` environment variable from the container.

You are done when `astrona submit --watch` shows every check passing. Keep the Deployment name, its label `app: shuttle` and the container name `app`.
