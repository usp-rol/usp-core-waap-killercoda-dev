<!--
SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland

SPDX-License-Identifier: GPL-3.0-only
-->

&#127919; In this step you will:

* Configure your CoreWaapService instance with repeat offender protection
* Access the backend without client identification
* Again, brute-force the login password
* Wait for the block to expire

> &#8987; Wait until the console on the right side shows `*** Scenario ready ***`

### Configure your CoreWaapService instance with repeat offender protection

> &#128270; If you are inexperienced with kubernetes scroll down to the solution section where you'll find a step-by-step guide.

Repeat offender protection counts error responses (violations) per client. A client causing more violations than allowed within a time window is temporarily blocked. Apply the following `CoreWaapService` resource configuration:

```yaml
apiVersion: waap.core.u-s-p.ch/v1alpha1
kind: CoreWaapService
metadata:
  name: juiceshop-usp-core-waap
  namespace: juiceshop
spec:
  rateLimiting:
    repeatOffender:
      clientIdentification:
        headerName: X-Forwarded-For
      violation:
        httpCodes:
          - "401"
        threshold: 5
        durationSecs: 30
  routes:
    - match:
        path: /
        pathType: PREFIX
      backend:
        address: juiceshop
        port: 8080
        protocol:
          selection: h1
```{{copy}}

This configuration (via `spec.rateLimiting.repeatOffender`):

* identifies clients by the value of the `X-Forwarded-For` request header (`clientIdentification.headerName`)
* counts `HTTP 401` backend responses as violations (`violation.httpCodes`)
* blocks a client for 30 seconds (`violation.durationSecs`) once it caused more than 5 violations (`violation.threshold`) within 30 seconds

<details>
<summary>hint</summary>

There is a file in your home directory with an example `CoreWaapService` definition ready to be applied using `kubectl apply -f` ...

</details>
<br />

<details>
<summary>solution</summary>

Create the USP Core WAAP instance using:

```shell
kubectl apply -f juiceshop-core-waap.yaml
```{{exec}}

and wait for its readiness:

```shell
kubectl wait pods \
  -l app.kubernetes.io/name=usp-core-waap-proxy \
  -n juiceshop \
  --for='condition=Ready' \
  --timeout 300s
```{{exec}}

</details>
<br />

> &#8987; Wait until the USP Core WAAP Pod is running before trying to access the backend (otherwise you'll get a HTTP 502 response)!

Even with the Pod running, the first requests might still fail for a few seconds (empty response or HTTP 502) until USP Core WAAP is fully set up. Wait until it answers successfully (identifying as client `192.0.2.1`, see below):

```shell
until curl -sf -o /dev/null \
  -H "X-Forwarded-For: 192.0.2.1" \
  http://127.0.0.1:30090/; do
  echo "waiting for USP Core WAAP..."; sleep 2
done; echo "USP Core WAAP ready"
```{{exec}}

### Access the backend without client identification

Access the Juice Shop via USP Core WAAP (node-port 30090) the same way as in the previous step:

```shell
curl -s -o /dev/null -w '%{http_code}\n' \
  -H "Content-Type: application/json" \
  -H "Origin: http://127.0.0.1:30090" \
  -d '{"email":"admin@juice-sh.op","password":"wrong"}' \
  http://127.0.0.1:30090/rest/user/login
```{{exec}}

<details>
<summary>example command output</summary>

```shell
403
```

</details>
<br />

The request is denied with `HTTP 403` before reaching the backend: with repeat offender protection enabled, every request **must** contain the client identification header (the status code is configurable via `clientIdentification.statusCodeIfMissing`).

> &#10071; In a real-world setup the `X-Forwarded-For` header is added by a load balancer or ingress controller in front of USP Core WAAP containing the client IP address. In this scenario you are directly accessing USP Core WAAP, therefore the `X-Forwarded-For` header is added to the curl commands simulating clients with different IP addresses.

> &#128270; The `Origin` header is sent like a browser does: USP Core WAAP [CSRF protection](https://docs.united-security-providers.ch/usp-core-waap/2.2.x/configuration/crd-doc/#corewaapservicespeccsrfpolicy) is enabled by default and denies `POST` requests without a matching `Origin` (`csrf_origin_mismatch`).

### Again, brute-force the login password

Repeat the brute-force attack, this time via USP Core WAAP as a client with IP address `203.0.113.10`:

```shell
for password in 123456 password qwerty letmein \
    admin admin1 admin12 admin123; do
  echo "${password}: $(curl -s -o /dev/null -w '%{http_code}' \
    -H "X-Forwarded-For: 203.0.113.10" \
    -H "Content-Type: application/json" \
    -H "Origin: http://127.0.0.1:30090" \
    -d "{\"email\":\"admin@juice-sh.op\",\"password\":\"${password}\"}" \
    http://127.0.0.1:30090/rest/user/login)"
done
```{{exec}}

<details>
<summary>example command output</summary>

```shell
123456: 401
password: 401
qwerty: 401
letmein: 401
admin: 401
admin1: 429
admin12: 429
admin123: 429
```

</details>
<br />

After exceeding the threshold of 5 failed login attempts, the attacker is blocked: all further requests are denied with `HTTP 429 Too Many Requests` without reaching the backend, **even when using the correct password**.

Other clients are not affected, i.e. the real administrator logging in from IP address `198.51.100.20`:

```shell
curl -s -o /dev/null -w '%{http_code}\n' \
  -H "X-Forwarded-For: 198.51.100.20" \
  -H "Content-Type: application/json" \
  -H "Origin: http://127.0.0.1:30090" \
  -d '{"email":"admin@juice-sh.op","password":"admin123"}' \
  http://127.0.0.1:30090/rest/user/login
```{{exec}}

<details>
<summary>example command output</summary>

```shell
200
```

</details>
<br />

The blocked requests are visible in the USP Core WAAP access log (identified by the `[access]` component), which is written with a short delay. Wait until the last login request is logged:

```shell
until kubectl logs \
  -n juiceshop \
  -l app.kubernetes.io/name=usp-core-waap-proxy \
  --tail=-1 \
  | grep 'request.path="/rest/user/login"' \
  | grep 'response.status=200' > /dev/null; do
  echo "waiting for access log..."; sleep 2
done; echo "access log written"
```{{exec}}

and show the last three login requests:

```shell
kubectl logs \
  -n juiceshop \
  -l app.kubernetes.io/name=usp-core-waap-proxy \
  --tail=-1 \
  | grep '\[access\]' \
  | grep 'request.path="/rest/user/login"' \
  | tail -3
```{{exec}}

<details>
<summary>example command output</summary>

```shell
[2026-12-15 14:37:02.631427][access] request.id="5a183025-88c1-43bd-bd4a-fd76daaeb31a" request.protocol="HTTP/1.1" request.method="POST" request.path="/rest/user/login" request.total_duration=0 request.body_bytes_received=50 request.headers.referer="-" request.headers.forwarded_proto="http" request.headers.forwarded_host="-" request.headers.forwarded_for="203.0.113.10" request.headers.useragent="curl/8.5.0" response.status=429 response.details="usp_dos_prevention_rate_limited" response.flags="-" response.body_bytes_sent=0 upstream.status="429" upstream.duration="-" upstream.connection_id="17" upstream.host="-" upstream.route="-" upstream.cluster="core.waap.cluster.backend-juiceshop-8080-h1" upstream.bytes_sent=0 upstream.bytes_received=0 client.id="-" client.address="203.0.113.10:0" client.local_address="10.244.0.7:8080" client.direct_address="10.244.0.1:18252" hostname="juiceshop-usp-core-waap-677fcdc5cb-sv458" 
[2026-12-15 14:37:02.638196][access] request.id="6b7ee359-83d0-455e-a31b-8a06a4dc5edd" request.protocol="HTTP/1.1" request.method="POST" request.path="/rest/user/login" request.total_duration=0 request.body_bytes_received=51 request.headers.referer="-" request.headers.forwarded_proto="http" request.headers.forwarded_host="-" request.headers.forwarded_for="203.0.113.10" request.headers.useragent="curl/8.5.0" response.status=429 response.details="usp_dos_prevention_rate_limited" response.flags="-" response.body_bytes_sent=0 upstream.status="429" upstream.duration="-" upstream.connection_id="18" upstream.host="-" upstream.route="-" upstream.cluster="core.waap.cluster.backend-juiceshop-8080-h1" upstream.bytes_sent=0 upstream.bytes_received=0 client.id="-" client.address="203.0.113.10:0" client.local_address="10.244.0.7:8080" client.direct_address="10.244.0.1:20605" hostname="juiceshop-usp-core-waap-677fcdc5cb-sv458" 
[2026-12-15 14:37:02.778383][access] request.id="691c7283-ca31-4bd6-9814-f2b539130966" request.protocol="HTTP/1.1" request.method="POST" request.path="/rest/user/login" request.total_duration=12 request.body_bytes_received=51 request.headers.referer="-" request.headers.forwarded_proto="http" request.headers.forwarded_host="127.0.0.1:30090" request.headers.forwarded_for="-" request.headers.useragent="curl/8.5.0" response.status=200 response.details="via_upstream" response.flags="-" response.body_bytes_sent=784 upstream.status="200" upstream.duration="-" upstream.connection_id="19" upstream.host="10.96.249.64:8080" upstream.route="-" upstream.cluster="core.waap.cluster.backend-juiceshop-8080-h1" upstream.bytes_sent=414 upstream.bytes_received=1174 client.id="-" client.address="198.51.100.20:0" client.local_address="10.244.0.7:8080" client.direct_address="10.244.0.1:1666" hostname="juiceshop-usp-core-waap-677fcdc5cb-sv458" 
```

</details>
<br />

The attacker's requests are denied by repeat offender protection (`response.status=429`, `response.details="usp_dos_prevention_rate_limited"`), while the request of the other client was forwarded to the backend (`response.details="via_upstream"`).

### Wait for the block to expire

The attacker is blocked for 30 seconds (`violation.durationSecs`). Repeat the login attempt of the attacker until it reaches the backend again:

```shell
until curl -s -o /dev/null -w '%{http_code}' \
  -H "X-Forwarded-For: 203.0.113.10" \
  -H "Content-Type: application/json" \
  -H "Origin: http://127.0.0.1:30090" \
  -d '{"email":"admin@juice-sh.op","password":"wrong"}' \
  http://127.0.0.1:30090/rest/user/login \
  | grep -vx 429 > /dev/null; do
  echo "$(date +%T) client 203.0.113.10 still blocked..."; sleep 5
done; echo "$(date +%T) client 203.0.113.10 unblocked"
```{{exec}}

> &#8987; Wait until the command above shows `client 203.0.113.10 unblocked`

After the block expired, the attacker can try again, but only 5 more passwords before being blocked for the next 30 seconds. This slows down a brute-force attack from hundreds of attempts per second to a few attempts per 30 seconds!

That's it! You have successfully slowed down a brute-force attack using USP Core WAAP repeat offender protection.
