<!--
SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland

SPDX-License-Identifier: GPL-3.0-only
-->

### Splendid!

> &#127937; You just protected the OWASP Juice Shop behind a Kubernetes Gateway API gateway using USP Core WAAP policies!

You have

* exposed an application through Envoy Gateway using a `Gateway` and an `HTTPRoute`
* attached a `WaapCorazaPolicy` (OWASP Core Rule Set) to the route, first detecting, then blocking attacks
* blocked repeat offenders using a `WaapRateLimitPolicy`

To start over without WAAP remove the policies:

```shell
kubectl delete -n waap-demo waapratelimitpolicy juiceshop
kubectl delete -n waap-demo waapcorazapolicy juiceshop
```{{exec}}

Further reading:

* [Kubernetes Gateway API](https://gateway-api.sigs.k8s.io/)
* [Envoy Gateway](https://gateway.envoyproxy.io/)
* [USP Core WAAP documentation](https://docs.united-security-providers.ch/usp-core-waap/)

Interested in the USP Core WAAP Gateway? **Get in touch via [development@united-security-providers.ch](mailto:development@united-security-providers.ch)**, or head over to the [USP Core WAAP](https://www.united-security-providers.ch/technology/application-security/web-application-api-protection-waap/) website.
