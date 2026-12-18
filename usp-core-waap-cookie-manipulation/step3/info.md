<!--
SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland

SPDX-License-Identifier: GPL-3.0-only
-->

&#127919; In this step you will:

* Configure request cookie manipulation
* Verify the cookies received by the backend

### Configure request cookie manipulation

The same named configuration holds response (`response`) and request (`request`) cookie manipulations. Extend the `httpbin-cookies` configuration to:

* **remove** the `_ga` tracking cookie (the backend does not need it)
* **overwrite** the value of the `debug` cookie with `false` **if present** (clients must not be able to enable a debug mode)

```yaml
apiVersion: waap.core.u-s-p.ch/v1alpha1
kind: CoreWaapService
metadata:
  name: httpbin-usp-core-waap
  namespace: httpbin
spec:
  cookieManipulation:
    defaultManipulationRef: httpbin-cookies
    configurations:
      - name: httpbin-cookies
        request:
          - name: _ga
            action: REMOVE
          - name: debug
            value: "false"
            action: OVERWRITE_IF_EXISTS
        response:
          - name: sessionId
            action: MODIFY_ATTRIBUTES_IF_COOKIE_PRESENT
            attributes:
              - name: HttpOnly
                value: ""
                action: ADD_IF_ABSENT
              - name: SameSite
                value: Strict
                action: OVERWRITE_IF_EXISTS_OR_ADD
              - name: Max-Age
                value: "3600"
                action: ADD_IF_ABSENT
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
  cookieManipulation:
    defaultManipulationRef: httpbin-cookies
    configurations:
      - name: httpbin-cookies
        request:
          - name: _ga
            action: REMOVE
          - name: debug
            value: "false"
            action: OVERWRITE_IF_EXISTS
        response:
          - name: sessionId
            action: MODIFY_ATTRIBUTES_IF_COOKIE_PRESENT
            attributes:
              - name: HttpOnly
                value: ""
                action: ADD_IF_ABSENT
              - name: SameSite
                value: Strict
                action: OVERWRITE_IF_EXISTS_OR_ADD
              - name: Max-Age
                value: "3600"
                action: ADD_IF_ABSENT
  routes:
    - match:
        path: /
        pathType: PREFIX
      backend:
        address: httpbin
        port: 8080
        protocol:
          selection: h1
EOF
```{{exec}}

</details>
<br />

Wait until the configuration is reloaded (indicated by the `_ga` cookie not reaching the backend anymore):

```shell
until ! curl -s \
  -b "_ga=GA1.1.1234567890.1765700000" \
  http://127.0.0.1:30090/cookies \
  | grep -q _ga; do
  echo "waiting for configuration reload..."; sleep 5
done; echo "configuration active"
```{{exec}}

> &#8987; Wait until the command above shows `configuration active`

### Verify the cookies received by the backend

Send the same cookies as in the first step again:

```shell
curl -s \
  -b "sessionId=8f14e45fceea167a; _ga=GA1.1.1234567890.1765700000; debug=true" \
  http://127.0.0.1:30090/cookies \
  | jq
```{{exec}}

<details>
<summary>expected command output</summary>

```shell
{
  "cookies": {
    "debug": "false",
    "sessionId": "8f14e45fceea167a"
  }
}
```

</details>
<br />

The `_ga` cookie was removed and the `debug` cookie value was overwritten before the request was forwarded to the backend, while the `sessionId` cookie was not changed.

`OVERWRITE_IF_EXISTS` only changes existing cookies. Send a request **without** a `debug` cookie to verify that none is added:

```shell
curl -s \
  -b "sessionId=8f14e45fceea167a" \
  http://127.0.0.1:30090/cookies \
  | jq
```{{exec}}

<details>
<summary>expected command output</summary>

```shell
{
  "cookies": {
    "sessionId": "8f14e45fceea167a"
  }
}
```

</details>
<br />

> &#128270; Request cookie manipulation is executed right before the request is forwarded to the backend (see [processing order](https://docs.united-security-providers.ch/usp-core-waap/2.2.x/configuration/processing-order/)), i.e. security features like Coraza (CRS) still inspect the cookies sent by the client.
