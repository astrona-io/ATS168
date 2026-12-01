---
title: Why Each Step Works
order: 1
summary: How the route attaches to the Gateway, what the status conditions mean, and how a request finds its Service.
---

# Why Each Step Works

This page explains what each step of the solution changes in the cluster. Read it after you finished the lab, or when a check stays red and you want to know why.

## How the route attaches

`parentRefs` names the Gateway `edge`. Without a `namespace`, the reference means the namespace of the route, which is also the namespace of the Gateway. The listener of `edge` allows routes from its own namespace by default, so Envoy Gateway accepts the route and writes `Accepted True` into its status. It then looks up each `backendRef`; when both Services exist with port 80, it writes `ResolvedRefs True`. The `route-accepted` check reads those two conditions.

## How a request finds its Service

Envoy Gateway turns the route into Envoy configuration and sends it to the proxy of `edge`. A request for `/bridge/` matches the `PathPrefix` `/bridge`, so the proxy forwards it to the endpoints of the Service `bridge`, and nginx there returns its file `bridge/index.html`, which holds `bridge-ok`. The path is passed on unchanged. The `bridge-path` and `scout-path` checks send their requests from `probe` to the proxy Service, the same way as in the solution.

## Why one route with two rules

Two separate HTTPRoutes, one per path, would route the same way. The task names one route, `fleet`, so the check can read its status. Rules in one route are independent: each one matches its own paths.
