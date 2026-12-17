<!--
SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland

SPDX-License-Identifier: GPL-3.0-only
-->

&#127919; In this step you will:

* Learn more about repeat offender configuration

### Repeat offender configuration

> &#128270; Refer to the [rate limiting documentation](https://docs.united-security-providers.ch/usp-core-waap/2.2.x/configuration/rate-limiting/#repeat-offender) for a complete description and the [API reference](https://docs.united-security-providers.ch/usp-core-waap/2.2.x/configuration/crd-doc/#corewaapservicespecratelimitingrepeatoffender) for all available configuration options.

Repeat offender protection is configured via `spec.rateLimiting.repeatOffender` and applies to all routes of a USP Core WAAP instance. The following example shows all available settings:

```yaml
spec:
  rateLimiting:
    repeatOffender:
      enabled: true
      clientIdentification:
        headerName: X-Forwarded-For
        statusCodeIfMissing: 403
      excludedClientIPs:
        - "10.0.0.10"
      violation:
        httpCodes:
          - "401"
          - "404"
          - "5xx"
        threshold: 10
        statusCode: 429
        durationSecs: 60
```

* `enabled` (default `true`)<br />
  enables / disables repeat offender protection
* `clientIdentification.headerName` (default `X-Forwarded-For`)<br />
  request header identifying a client
* `clientIdentification.statusCodeIfMissing` (default `403`)<br />
  status code returned for requests missing the client identification header
* `excludedClientIPs` (default none)<br />
  client IP addresses never blocked (i.e. monitoring systems or internal scanners)
* `violation.httpCodes` (default `4xx`, `5xx`)<br />
  status codes counted as violation, either single codes (i.e. `"404"`) or ranges (i.e. `"4xx"` for 400-499)
* `violation.threshold` (default `10`)<br />
  number of violations after which a client is blocked
* `violation.durationSecs` (default `60`)<br />
  time window to count violations and duration of a block
* `violation.statusCode` (default `429`)<br />
  status code returned for requests of a blocked client

> &#10071; Choose `violation.httpCodes` carefully: using the default `4xx` and `5xx` ranges, legitimate clients might be blocked as well, i.e. by missing resources (`HTTP 404`) referenced by a web page or backend errors (`HTTP 5xx`) not caused by the client.

### Client identification

Violations are counted per value of the client identification header, typically the `X-Forwarded-For` header set by a load balancer or ingress controller in front of USP Core WAAP.

> &#10071; Make sure the client identification header can't be set by clients themselves (i.e. the load balancer must overwrite the `X-Forwarded-For` header), otherwise an attacker evades a block by simply changing the header value with every request.

Repeat offender protection is executed as one of the first features on a request (see [processing order](https://docs.united-security-providers.ch/usp-core-waap/2.2.x/configuration/processing-order/)), i.e. blocked clients are denied before any further (more expensive) processing like Coraza (CRS) or OpenAPI validation takes place, and the client identification header is evaluated before [header filtering](https://docs.united-security-providers.ch/usp-core-waap/2.2.x/configuration/header-filtering/) or [header manipulation](https://docs.united-security-providers.ch/usp-core-waap/2.2.x/configuration/header-manipulation/) apply.
