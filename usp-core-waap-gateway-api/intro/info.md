<!--
SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland

SPDX-License-Identifier: GPL-3.0-only
-->

### Introduction

The [Kubernetes Gateway API](https://gateway-api.sigs.k8s.io/) is the successor of the Ingress API. It splits the responsibilities of exposing an application into role oriented resources:

* `GatewayClass`: the implementation (here [Envoy Gateway](https://gateway.envoyproxy.io/)), managed by the infrastructure provider
* `Gateway`: the entry point with its listeners (ports, protocols), managed by the cluster operator
* `HTTPRoute`: how requests for a hostname/path reach a backend service, managed by the application team

**USP Core WAAP** plugs into Envoy Gateway via the **USP WAAP extension server**: the Envoy proxies of a gateway run the USP Core WAAP proxy image, and application teams attach WAAP policies like `WaapCorazaPolicy` (OWASP Core Rule Set) or `WaapRateLimitPolicy` (repeat offender protection) to their `HTTPRoute` – the same way as Gateway API policies.

In this scenario you will expose the deliberately insecure [OWASP Juice Shop](https://owasp.org/www-project-juice-shop/) through a gateway and protect it step by step.

> &#10071; This scenario runs **locally in a kind cluster only** (`make up SCENARIO=usp-core-waap-gateway-api`): killercoda exposes ports only through its TLS terminating reverse proxy with generated hostnames, which does not work with hostname based gateway routing.

> &#10071; There are **no public demo images** of the USP Core WAAP Gateway. The scenario first checks whether the configured images can be pulled. If not, get in touch via [development@united-security-providers.ch](mailto:development@united-security-providers.ch) to acquire temporary access credentials.

### Conventions

Throughout the scenario, the following conventions are used:

> &#10071; Important information

> &#128270; Additional details

> &#8987; Wait for a condition prior to continue
