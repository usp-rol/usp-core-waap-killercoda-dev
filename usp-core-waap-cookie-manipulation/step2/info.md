<!--
SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland

SPDX-License-Identifier: GPL-3.0-only
-->

&#127919; In this step you will:

* Configure response cookie manipulation in log only mode
* Inspect the USP Core WAAP logs
* Enforce the response cookie manipulation

### Configure response cookie manipulation in log only mode

Cookie manipulation is configured within the `CoreWaapService` resource via `spec.cookieManipulation`, which holds a list of named configurations. A configuration can be applied to all routes via `spec.cookieManipulation.defaultManipulationRef` (or per route via `spec.routes[].cookieManipulationRef`).

To harden the `sessionId` cookie, its attributes are modified using the `MODIFY_ATTRIBUTES_IF_COOKIE_PRESENT` action (keeping the cookie value as set by the backend). As changing cookie attributes might break an application, the configuration is first applied in log only mode (`logOnly: true`), only logging what would be changed:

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
        logOnly: true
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
        logOnly: true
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

The configuration is reloaded by the running USP Core WAAP instance (no restart required), which might take a minute or two. Let the backend set the `sessionId` cookie again until USP Core WAAP logs the cookie manipulation it would apply:

```shell
until kubectl logs \
  -n httpbin \
  -l app.kubernetes.io/name=usp-core-waap-proxy \
  --tail=-1 \
  | grep 'cookie_manipulation' \
  | grep 'sessionId' > /dev/null; do
  curl -s -o /dev/null \
    "http://127.0.0.1:30090/cookies/set/sessionId/8f14e45fceea167a"
  echo "waiting for configuration reload..."; sleep 5
done; echo "configuration active"
```{{exec}}

> &#8987; Wait until the command above shows `configuration active`

### Inspect the USP Core WAAP logs

Show the logged cookie manipulation:

```shell
kubectl logs \
  -n httpbin \
  -l app.kubernetes.io/name=usp-core-waap-proxy \
  --tail=-1 \
  | grep 'cookie_manipulation' \
  | grep 'sessionId' \
  | tail -1
```{{exec}}

<details>
<summary>example command output</summary>

```shell
[2026-12-15 13:22:08.636141][warn][dynamic_modules][5][.../cookie-manipulation-plugin@v0.3.4/internal/plugin.go:246][cookie_manipulation_filter-plugin] msg="attribute action" phase="OnResponseHeaders" action="ADD_IF_ABSENT" cookie="sessionId" attribute="Max-Age" value="3600" request-id="9f834622-532e-47ec-8d7f-642e6a4a3cac"
```

</details>
<br />

The response itself is not changed yet:

```shell
curl -s -o /dev/null -D - \
  "http://127.0.0.1:30090/cookies/set/sessionId/8f14e45fceea167a" \
  | grep -i set-cookie
```{{exec}}

<details>
<summary>expected command output</summary>

```shell
set-cookie: sessionId=8f14e45fceea167a; Path=/
```

</details>
<br />

### Enforce the response cookie manipulation

Having verified the logged cookie manipulation, enforce it by setting `logOnly: false` (or by removing `logOnly`, as `false` is its default):

```shell
kubectl patch corewaapservice httpbin-usp-core-waap \
  -n httpbin \
  --type=json \
  -p '[{"op": "replace",
        "path": "/spec/cookieManipulation/configurations/0/logOnly",
        "value": false}]'
```{{exec}}

<details>
<summary>expected command output</summary>

```shell
corewaapservice.waap.core.u-s-p.ch/httpbin-usp-core-waap patched
```

</details>
<br />

Wait until the configuration is reloaded (indicated by the `HttpOnly` attribute being added):

```shell
until curl -s -o /dev/null -D - \
  "http://127.0.0.1:30090/cookies/set/sessionId/8f14e45fceea167a" \
  | grep -qi httponly; do
  echo "waiting for configuration reload..."; sleep 5
done; echo "configuration active"
```{{exec}}

> &#8987; Wait until the command above shows `configuration active`

```shell
curl -s -o /dev/null -D - \
  "http://127.0.0.1:30090/cookies/set/sessionId/8f14e45fceea167a" \
  | grep -i set-cookie
```{{exec}}

<details>
<summary>expected command output</summary>

```shell
set-cookie: sessionId=8f14e45fceea167a; Path=/; Max-Age=3600; HttpOnly; SameSite=Strict
```

</details>
<br />

The `sessionId` cookie is now set including the `HttpOnly`, `SameSite=Strict` and `Max-Age=3600` attributes, while its value is still the one set by the backend.

> &#128270; The `Secure` attribute (cookie only sent via HTTPS) can be added the same way. It is not used in this scenario, as the curl commands access USP Core WAAP via plain HTTP.
