<!--
SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland

SPDX-License-Identifier: GPL-3.0-only
-->

&#127919; In this step you will:

* Configure your CoreWaapService instance
* Inspect cookies set by the backend
* Inspect cookies received by the backend

> &#8987; Wait until the console on the right side shows `*** Scenario ready ***`

### Configure your CoreWaapService instance

> &#128270; If you are inexperienced with kubernetes scroll down to the solution section where you'll find a step-by-step guide.

Having the USP Core WAAP operator installed and ready to go, you can configure the USP Core WAAP `instance` by applying the following `CoreWaapService` resource configuration (not using any cookie manipulation yet):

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

### Inspect cookies set by the backend

The httpbin `/cookies/set/<name>/<value>` endpoint sets the given cookie using a `Set-Cookie` response header (and redirects to `/cookies`). Let the backend set a `sessionId` cookie via USP Core WAAP (node-port 30090) and look at the response headers (`-D -` prints the response headers, the body is discarded):

```shell
curl -s -o /dev/null -D - \
  "http://127.0.0.1:30090/cookies/set/sessionId/8f14e45fceea167a"
```{{exec}}

<details>
<summary>example command output</summary>

```shell
HTTP/1.1 302 Found
server: envoy
date: Tue, 15 Dec 2026 13:20:36 GMT
content-type: text/html; charset=utf-8
content-length: 223
location: /cookies
set-cookie: sessionId=8f14e45fceea167a; Path=/
access-control-allow-origin: *
access-control-allow-credentials: true
```

</details>
<br />

The `sessionId` cookie is set without any security attributes:

* missing `HttpOnly`: the cookie is accessible by JavaScript, i.e. it can be stolen by a cross-site scripting (XSS) attack
* missing `SameSite`: browsers apply their own default (`Lax` in most browsers), i.e. the protection against cross-site request forgery (CSRF) depends on the browser in use
* missing `Max-Age` or `Expires`: the cookie lifetime depends on the browser session

### Inspect cookies received by the backend

The httpbin `/cookies` endpoint returns the cookies it received as JSON. Send a request including the session cookie as well as a tracking cookie (`_ga`) and a `debug` cookie:

```shell
curl -s \
  -b "sessionId=8f14e45fceea167a; _ga=GA1.1.1234567890.1765700000; debug=true" \
  http://127.0.0.1:30090/cookies \
  | jq
```{{exec}}

<details>
<summary>example command output</summary>

```shell
{
  "cookies": {
    "_ga": "GA1.1.1234567890.1765700000",
    "debug": "true",
    "sessionId": "8f14e45fceea167a"
  }
}
```

</details>
<br />

All cookies sent by the client are forwarded to the backend, including the `debug` cookie which might enable unwanted application behavior.

In the next steps you will fix both issues using USP Core WAAP cookie manipulation, without changing the backend.
