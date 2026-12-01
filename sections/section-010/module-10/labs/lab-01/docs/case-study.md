# Starting Environment

The namespace `starfleet-168-010-01-01` runs the Deployment `scout` with two nginx pods. The pods carry the label `app: scout`, and their container `web` listens on port 80. The pod `probe` in the same namespace has `curl` and `nslookup` for requests from inside the cluster. No Service and no ConfigMap of your own exist yet.
