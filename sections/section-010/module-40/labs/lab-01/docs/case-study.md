# Starting Environment

The namespace `starfleet-168-010-04-01` runs the Deployment `logbook`: one busybox container named `app` that writes its pod name into `/data/boot.log` each time it starts and then waits. `/data` is an `emptyDir` volume, so the log is lost every time the pod is replaced. The cluster has the default StorageClass `standard` from kind. No PersistentVolumeClaim exists yet.
