<!--
SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland

SPDX-License-Identifier: GPL-3.0-only
-->

&#127919; In this step you will:

* Configure response header manipulation
* Verify the manipulated response headers

### Configure response header manipulation

The same named configuration holds request (`request`) and response (`response`) header manipulations. Extend the `httpbin-headers` configuration to:

* **remove** the permissive CORS response headers `Access-Control-Allow-Origin` and `Access-Control-Allow-Credentials`
* **add** the security headers `X-Content-Type-Options: nosniff` and `X-Frame-Options: DENY`, **overwriting** any value sent by the backend
* **add** the `Cache-Control: no-store` response header **only if absent** (responses explicitly declared as cacheable by the backend stay cacheable)

```yaml
apiVersion: waap.core.u-s-p.ch/v1alpha1
kind: CoreWaapService
metadata:
  name: httpbin-usp-core-waap
  namespace: httpbin
spec:
  headerManipulation:
    configurations:
      - name: httpbin-headers
        request:
          - name: Referer
            action: REMOVE
          - name: X-Waap-Protected
            value: "true"
            action: OVERWRITE_IF_EXISTS_OR_ADD
          - name: Accept-Language
            value: en
            action: ADD_IF_ABSENT
        response:
          - name: Access-Control-Allow-Origin
            action: REMOVE
          - name: Access-Control-Allow-Credentials
            action: REMOVE
          - name: X-Content-Type-Options
            value: nosniff
            action: OVERWRITE_IF_EXISTS_OR_ADD
          - name: X-Frame-Options
            value: DENY
            action: OVERWRITE_IF_EXISTS_OR_ADD
          - name: Cache-Control
            value: no-store
            action: ADD_IF_ABSENT
  routes:
    - match:
        path: /
        pathType: PREFIX
      headerManipulationRef: httpbin-headers
      backend:
        address: httpbin
        port: 8080
        protocol:
          selection: h1
```{{copy}}

<details>
<summary>solution</summary>

Apply the updated `CoreWaapService` using:

```shell
cat << EOF | kubectl apply -f -
apiVersion: waap.core.u-s-p.ch/v1alpha1
kind: CoreWaapService
metadata:
  name: httpbin-usp-core-waap
  namespace: httpbin
spec:
  headerManipulation:
    configurations:
      - name: httpbin-headers
        request:
          - name: Referer
            action: REMOVE
          - name: X-Waap-Protected
            value: "true"
            action: OVERWRITE_IF_EXISTS_OR_ADD
          - name: Accept-Language
            value: en
            action: ADD_IF_ABSENT
        response:
          - name: Access-Control-Allow-Origin
            action: REMOVE
          - name: Access-Control-Allow-Credentials
            action: REMOVE
          - name: X-Content-Type-Options
            value: nosniff
            action: OVERWRITE_IF_EXISTS_OR_ADD
          - name: X-Frame-Options
            value: DENY
            action: OVERWRITE_IF_EXISTS_OR_ADD
          - name: Cache-Control
            value: no-store
            action: ADD_IF_ABSENT
  routes:
    - match:
        path: /
        pathType: PREFIX
      headerManipulationRef: httpbin-headers
      backend:
        address: httpbin
        port: 8080
        protocol:
          selection: h1
EOF
```{{exec}}

</details>
<br />

Wait until the configuration is reloaded (indicated by the added `X-Content-Type-Options` response header):

```shell
until curl -s -o /dev/null -D - http://127.0.0.1:30090/get \
  | grep -qi x-content-type-options; do
  echo "waiting for configuration reload..."; sleep 5
done; echo "configuration active"
```{{exec}}

> &#8987; Wait until the command above shows `configuration active`

### Verify the manipulated response headers

Look at the response headers again:

```shell
curl -s -o /dev/null -D - http://127.0.0.1:30090/get
```{{exec}}

<details>
<summary>example command output</summary>

```shell
HTTP/1.1 200 OK
server: envoy
date: Mon, 14 Dec 2026 14:38:34 GMT
content-type: application/json
content-length: 386
x-content-type-options: nosniff
x-frame-options: DENY
cache-control: no-store
```

</details>
<br />

The CORS headers are gone, while the security headers and `cache-control: no-store` were added. The httpbin `/cache/{n}` endpoint declares its response as cacheable for `n` seconds by itself:

```shell
curl -s -o /dev/null -D - http://127.0.0.1:30090/cache/60 \
  | grep -i cache-control
```{{exec}}

<details>
<summary>expected command output</summary>

```shell
cache-control: public, max-age=60
```

</details>
<br />

As `Cache-Control` is configured using `ADD_IF_ABSENT`, the value set by the backend is kept.

> &#10071; Response header manipulation is executed **before** response [header filtering](https://docs.united-security-providers.ch/usp-core-waap/2.2.x/configuration/header-filtering/) (see [processing order](https://docs.united-security-providers.ch/usp-core-waap/2.2.x/configuration/processing-order/)): when adding a custom response header not part of the allowed response headers, it has to be allowed via `response.allow` of a header filter too, otherwise it is removed again.
