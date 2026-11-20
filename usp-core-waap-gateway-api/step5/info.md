<!--
SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland

SPDX-License-Identifier: GPL-3.0-only
-->

&#127919; In this step you will block repeat offenders using a `WaapRateLimitPolicy`

### Attach a WaapRateLimitPolicy

Attackers usually try many variants until one passes. The repeat offender protection blocks a client completely (with `429`, also for harmless requests) once it caused more than 3 violations (responses `403`) within 30 seconds:

```shell
cat 30-repeat-offender.yaml
kubectl apply -f 30-repeat-offender.yaml
kubectl wait waapratelimitpolicy/juiceshop -n waap-demo --timeout=60s \
  --for=jsonpath='{.status.ancestors[0].conditions[?(@.type=="Accepted")].status}'=True
```{{exec}}

> &#128270; Only `403` counts as a violation here (the default would be all `4xx` and `5xx`), so a mistyped password (`401`) or a missing page (`404`) does not block a user.

### Trigger it

<!-- test:exec
# local test only: wait until the policy is active (start page answered with 429 after attacks)
for i in 1 2 3 4 5; do curl -s -o /dev/null -H 'Host: juiceshop.localhost' 'http://localhost:30080/rest/products/search?q=%3Cscript%3E'; done
[ "$(curl -s -o /dev/null -w '%{http_code}' -H 'Host: juiceshop.localhost' http://localhost:30080/)" = 429 ]
-->

Send the same attack five times:

```shell
for i in 1 2 3 4 5; do
  curl -s -o /dev/null -w '%{http_code} ' -H 'Host: juiceshop.localhost' \
    'http://localhost:30080/rest/products/search?q=%3Cscript%3E'
done; echo
```{{exec}}

After three `403` the client is blocked: `403 403 403 429 429`. The start page is blocked as well now:

```shell
curl -s -o /dev/null -w '%{http_code}\n' -H 'Host: juiceshop.localhost' http://localhost:30080/
```{{exec}}

The gateway logs the blocked client:

```shell
bash waf-logs.sh | grep 'repeat offender'
```{{exec}}

After 30 seconds the client is released again:

```shell
sleep 30
curl -s -o /dev/null -w '%{http_code}\n' -H 'Host: juiceshop.localhost' http://localhost:30080/
```{{exec}}

Confirm by pressing `CHECK`{{}}
