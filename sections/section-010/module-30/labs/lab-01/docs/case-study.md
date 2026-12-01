# Starting Environment

The namespace `starfleet-168-010-03-01` runs the Deployment `shuttle`: one busybox container named `app` that sleeps. Its manifest sets two environment variables directly: `MODE=cruise` and `TOKEN=T0k3n-4815`. The token is a credential, so it must not stay in the Deployment manifest or in the environment of the container. No ConfigMap or Secret of yours exists yet.
