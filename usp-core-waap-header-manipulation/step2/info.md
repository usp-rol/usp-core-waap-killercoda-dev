<!--
SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland

SPDX-License-Identifier: GPL-3.0-only
-->

&#127919; In this step you will:

* Configure request header manipulation
* Verify the manipulated request headers

### Configure request header manipulation

Header manipulation is configured within the `CoreWaapService` resource via `spec.headerManipulation`, which holds a list of named configurations. A route uses a configuration by referencing its name via `spec.routes[].headerManipulationRef`.

Reconfigure your USP Core WAAP instance to:

* **remove** the `Referer` request header (the backend does not need to know where the user came from)
* **add** the `X-Waap-Protected: true` request header, **overwriting** any value sent by a client (i.e. the backend can rely on it)
* **add** the `Accept-Language: en` request header **only if absent** (a default for clients not sending a preferred language)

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

<details>
<summary>example command output</summary>

```shell
corewaapservice.waap.core.u-s-p.ch/httpbin-usp-core-waap configured
```

</details>
<br />

The configuration is reloaded by the running USP Core WAAP instance (no restart required), which might take a minute or two. Wait until the backend receives the added `X-Waap-Protected` header:

```shell
until curl -s http://127.0.0.1:30090/headers \
  | grep -q X-Waap-Protected; do
  echo "waiting for configuration reload..."; sleep 5
done; echo "configuration active"
```{{exec}}

> &#8987; Wait until the command above shows `configuration active`

### Verify the manipulated request headers

Send the same request as in the previous step again:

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
    "Accept-Language": "en",
    "Host": "httpbin",
    "User-Agent": "curl/8.5.0",
    "X-Envoy-Expected-Rq-Timeout-Ms": "15000",
    "X-Envoy-Original-Host": "127.0.0.1:30090",
    "X-Forwarded-Host": "127.0.0.1:30090",
    "X-Waap-Protected": "true"
  }
}
```

</details>
<br />

The `Referer` header was removed while `X-Waap-Protected` and `Accept-Language` were added before the request was forwarded to the backend.

Now send a preferred language and try to spoof the `X-Waap-Protected` header:

```shell
curl -s \
  -H "Accept-Language: de-CH" \
  -H "X-Waap-Protected: false" \
  http://127.0.0.1:30090/headers \
  | jq
```{{exec}}

<details>
<summary>example command output</summary>

```shell
{
  "headers": {
    "Accept": "*/*",
    "Accept-Language": "de-CH",
    "Host": "httpbin",
    "User-Agent": "curl/8.5.0",
    "X-Envoy-Expected-Rq-Timeout-Ms": "15000",
    "X-Envoy-Original-Host": "127.0.0.1:30090",
    "X-Forwarded-Host": "127.0.0.1:30090",
    "X-Waap-Protected": "true"
  }
}
```

</details>
<br />

The `Accept-Language` header sent by the client is kept (`ADD_IF_ABSENT`) while the backend still receives `X-Waap-Protected: true` (`OVERWRITE_IF_EXISTS_OR_ADD`).

> &#128270; Request header manipulation is executed after [header filtering](https://docs.united-security-providers.ch/usp-core-waap/2.2.x/configuration/header-filtering/) (see [processing order](https://docs.united-security-providers.ch/usp-core-waap/2.2.x/configuration/processing-order/)): headers added by header manipulation are therefore never removed by header filtering, while unknown headers sent by a client (i.e. `X-Waap-Protected`) are removed by header filtering in the first place.
