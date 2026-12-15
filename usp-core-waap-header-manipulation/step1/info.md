<!--
SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland

SPDX-License-Identifier: GPL-3.0-only
-->

&#127919; In this step you will:

* Configure your CoreWaapService instance
* Inspect request headers received by the backend
* Inspect response headers sent by the backend

> &#8987; Wait until the console on the right side shows `*** Scenario ready ***`

### Configure your CoreWaapService instance

> &#128270; If you are inexperienced with kubernetes scroll down to the solution section where you'll find a step-by-step guide.

Having the USP Core WAAP operator installed and ready to go, you can configure the USP Core WAAP `instance` by applying the following `CoreWaapService` resource configuration (not using any header manipulation yet):

```yaml
apiVersion: waap.core.u-s-p.ch/v1alpha1
kind: CoreWaapService
metadata:
  name: httpbin-usp-core-waap
  namespace: httpbin
spec:
  routes:
    - match:
        path: /
        pathType: PREFIX
      backend:
        address: httpbin
        port: 8080
        protocol:
          selection: h1
```{{copy}}

<details>
<summary>hint</summary>

There is a file in your home directory with an example `CoreWaapService` definition ready to be applied using `kubectl apply -f` ...

</details>
<br />

<details>
<summary>solution</summary>

Create the USP Core WAAP instance using:

```shell
kubectl apply -f httpbin-core-waap.yaml
```{{exec}}

and wait for its readiness:

```shell
kubectl wait pods \
  -l app.kubernetes.io/name=usp-core-waap-proxy \
  -n httpbin \
  --for='condition=Ready' \
  --timeout 300s
```{{exec}}

</details>
<br />

> &#8987; Wait until the USP Core WAAP Pod is running before trying to access the backend (otherwise you'll get a HTTP 502 response)!

Even with the Pod running, the first requests might still fail for a few seconds (empty response or HTTP 502) until USP Core WAAP is fully set up. Wait until it answers successfully:

```shell
until curl -sf -o /dev/null http://127.0.0.1:30090/; do
  echo "waiting for USP Core WAAP..."; sleep 2
done; echo "USP Core WAAP ready"
```{{exec}}

### Inspect request headers received by the backend

The httpbin `/headers` endpoint returns the request headers it received as JSON. Access it via USP Core WAAP (node-port 30090) sending an additional `Referer` header:

```shell
curl -s \
  -H "Referer: https://intranet.example.com/secret-project/overview" \
  http://127.0.0.1:30090/headers \
  | jq
```{{exec}}

<details>
<summary>example command output</summary>

```shell
{
  "headers": {
    "Accept": "*/*",
    "Host": "httpbin",
    "Referer": "https://intranet.example.com/secret-project/overview",
    "User-Agent": "curl/8.5.0",
    "X-Envoy-Expected-Rq-Timeout-Ms": "15000",
    "X-Envoy-Original-Host": "127.0.0.1:30090",
    "X-Forwarded-Host": "127.0.0.1:30090"
  }
}
```

</details>
<br />

> &#128270; Note the `Referer` header leaking an internal URL to the backend. USP Core WAAP [header filtering](https://docs.united-security-providers.ch/usp-core-waap/2.2.x/configuration/header-filtering/) only removes headers not part of the allowed list, and `Referer` is a standard request header.

### Inspect response headers sent by the backend

Now look at the response headers httpbin returns (`-D -` prints the response headers, the body is discarded):

```shell
curl -s -o /dev/null -D - http://127.0.0.1:30090/get
```{{exec}}

<details>
<summary>example command output</summary>

```shell
HTTP/1.1 200 OK
server: envoy
date: Mon, 14 Dec 2026 14:36:27 GMT
content-type: application/json
content-length: 323
access-control-allow-origin: *
access-control-allow-credentials: true
```

</details>
<br />

Two things are worth noting:

* httpbin returns a very permissive [CORS](https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/CORS) policy (`access-control-allow-origin: *` combined with `access-control-allow-credentials: true`) on every response
* security related response headers like `x-content-type-options` or `x-frame-options` are missing

In the next steps you will fix both issues using USP Core WAAP header manipulation, without changing the backend.
