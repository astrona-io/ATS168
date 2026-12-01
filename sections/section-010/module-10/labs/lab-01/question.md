# Expose A Deployment And Reach It By Name

The namespace `starfleet-168-010-01-01` runs the Deployment `scout` (two nginx pods, label `app: scout`, container port 80) and the pod `probe`, which has `curl`.

1. Create a ClusterIP Service `scout` on port 80 that sends traffic to the `scout` pods.
2. Create the ConfigMap `bridge-config` with the key `upstream`. Its value is a DNS name of the Service `scout` that the pod `probe` can use, optionally as an `http://` URL.
3. Create a NodePort Service `scout-nodeport` that sends node port `30080` to the `scout` pods on their port 80.

You are done when `astrona submit --watch` shows every check passing. Do not change the Deployment `scout` or the pod `probe`, and do not use an IP address in `upstream`.
