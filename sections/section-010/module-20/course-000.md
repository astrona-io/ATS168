# Ingress And The Gateway API

A Service of type LoadBalancer gives one application one external address. A real website has many parts: a front page, an API, a status page. Giving each part its own load balancer is costly and hard to manage. Instead, clusters run one entry point for HTTP that reads each request and sends it to the right Service by host name and path.

This module shows how HTTP traffic gets into a cluster, first with the older Ingress API and then with the Gateway API, which is the newer standard. You install nothing by hand: your playground already runs Envoy Gateway, one implementation of the Gateway API.

**KCNA link:** Kubernetes Fundamentals — Networking

## What you will learn

After this module, you can:

- explain why clusters route HTTP through one entry point instead of one load balancer per Service;
- read an Ingress and explain why it needs an Ingress controller;
- name the Gateway API objects GatewayClass, Gateway and HTTPRoute, and who owns each one;
- route two URL paths to two Services with an HTTPRoute, and read its status.

## How the module is laid out

**HTTP Into The Cluster** explains the entry point and the Ingress API. **The Gateway API** introduces its objects and the roles behind them, and creates a Gateway. **Route Traffic With HTTPRoute** attaches routes to that Gateway and tests them. A graded lab follows that part, and a knowledge check closes the module.

## Before you start

You should know Services and their DNS names from the module Services And DNS. This module also builds on ideas from the Foundation courses:

- HTTP requests, status codes, headers and load balancing, from [Networking Fundamentals: HTTP, Load Balancing And Troubleshooting](https://github.com/astrona-io/ATS159).
- Ports and the difference between an address and a port, from [Networking Fundamentals: Ports, TCP And UDP](https://github.com/astrona-io/ATS156).

## Your playground

Your playground is a kind cluster with one control plane node and one worker node. Envoy Gateway runs in the namespace `envoy-gateway-system`, and the GatewayClass `eg` points at it. The namespace `starfleet` runs two small web applications, `bridge` and `scout`, each behind a ClusterIP Service of the same name on port 80, and the pod `probe` with `curl`. `bridge` answers `bridge-ok` on `/bridge/`, and `scout` answers `scout-ok` on `/scout/`. No Gateway and no route exist yet.

Start your playground now and keep it running while you read:

<!-- astrona:playground -->
