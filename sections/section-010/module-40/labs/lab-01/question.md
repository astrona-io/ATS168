# Keep Data Across Pod Restarts With A PVC

The Deployment `logbook` in `starfleet-168-010-04-01` keeps its data in an `emptyDir` volume at `/data`. Each start of its container appends the pod name to `/data/boot.log`.

1. Create a PersistentVolumeClaim `logbook` that requests `1Gi` with the access mode `ReadWriteOnce` from the StorageClass `standard`.
2. Replace the `emptyDir` volume of the Deployment with the claim, still mounted at `/data`.
3. Write the line `stardate 4815` into `/data/captain.log` from the running pod.
4. Delete the pod, so the Deployment starts a new one.

You are done when `astrona submit --watch` shows every check passing. Keep the Deployment name, its label `app: logbook`, the container name `app` and its command.
