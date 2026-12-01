---
title: Common Mistakes
order: 2
summary: The mistakes that keep a check red in this lab, and how to fix each one.
---

# Common Mistakes

Each mistake below keeps one check red. The fix is always one or two commands.

## `route-accepted` says the route must name the Gateway

`parentRefs` is missing or names another Gateway. Add `parentRefs: [{name: edge}]` to the spec and apply again.

## `ResolvedRefs` is `False`

A `backendRef` names a Service that does not exist, or a port the Service does not have. Read the reason:

```sh
kubectl -n starfleet-168-010-02-01 get httproute fleet -o jsonpath='{range .status.parents[0].conditions[*]}{.type}={.status} {.reason}{"\n"}{end}'
```

`BackendNotFound` means a wrong name. The port must be the Service port, 80.

## A path check fails with a correct status

The route sends the path to the wrong Service, for example `/scout` to `bridge`. Compare each `value` with the `name` below it. Also check the match type: `Exact` with the value `/bridge` matches only `/bridge`, not `/bridge/`, which the check requests. Use `PathPrefix`.

## The route is in another namespace

A route in `default` that names `edge` does not attach: the Gateway lives in `starfleet-168-010-02-01`, and its listener accepts routes only from its own namespace. Create the route in `starfleet-168-010-02-01`.
