---
title: Common Mistakes
order: 2
summary: The mistakes that keep a check red in this lab, and how to fix each one.
---

# Common Mistakes

Each mistake below keeps one check red. The fix is always one or two commands.

## The claim stays `Pending`

No pod uses it yet: the Deployment still mounts the `emptyDir`, or the `claimName` has a typo. Check the event:

```sh
kubectl -n starfleet-168-010-04-01 describe pvc logbook | tail -3
```

`WaitForFirstConsumer` means no pod uses the claim. A message such as `storageclass.storage.k8s.io "fast" not found` means the class name is wrong.

## The claim has the wrong size, mode or class

The `spec` of a bound claim cannot be changed in place, except to grow its size where the class allows. Delete the Deployment's use of it, delete the claim, and create it again:

```sh
kubectl -n starfleet-168-010-04-01 delete pvc logbook
```

## `log-kept` says only the current pod has started on this volume

The log was written, but the pod was not replaced afterwards, or it was replaced while `/data` was still the `emptyDir`. Delete the pod once more:

```sh
kubectl -n starfleet-168-010-04-01 delete pod -l app=logbook
```

## `captain.log` is missing in the new pod

The line was written before the claim was mounted, into the `emptyDir`, and was lost with that pod. Write it again now that `/data` is the claim, then delete the pod.
