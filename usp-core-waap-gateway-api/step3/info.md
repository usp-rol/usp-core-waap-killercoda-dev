<!--
SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland

SPDX-License-Identifier: GPL-3.0-only
-->

&#127919; In this step you will attach a `WaapCorazaPolicy` to the Juice Shop `HTTPRoute` in `DETECT` mode

### Attach a WaapCorazaPolicy

A `WaapCorazaPolicy` enables [Coraza](https://coraza.io/) with the [OWASP Core Rule Set](https://coreruleset.org/) for the routes it targets. In mode `DETECT` it only logs what it would block - a good way to start without risking false positives:

```shell
cat 20-coraza-detect.yaml
```{{exec}}

> &#128270; The rule exception handles a false positive: Juice Shop notifications use socket.io, whose long polling posts `text/plain`, which the Core Rule Set does not allow by default (rule 920420).

```shell
kubectl apply -f 20-coraza-detect.yaml
kubectl wait waapcorazapolicy/juiceshop -n waap-demo --timeout=60s \
  --for=jsonpath='{.status.ancestors[0].conditions[?(@.type=="Accepted")].status}'=True
```{{exec}}

> &#128270; Like Gateway API policies, Envoy Gateway reports in the policy status whether the policy was accepted for its target (`kubectl get waapcorazapolicy -n waap-demo juiceshop -o yaml`).

### Repeat the SQL-injection

Login again using the SQL-injection and inspect the WAF rule hits of the gateway proxy (`waf-logs.sh` filters the Envoy logs to `time  rule id  uri  message`):

```shell
curl -s -o /dev/null -w '%{http_code}\n' -H 'Host: juiceshop.localhost' -H 'Content-Type: application/json' \
  -d '{"email":"'"'"' OR 1=1--","password":"x"}' \
  http://localhost:30080/rest/user/login
bash waf-logs.sh | grep 942100
```{{exec}}

The login still succeeds (`200`), but the proxy detected it:

```
13:40:02  942100  /rest/user/login  SQL Injection Attack Detected via libinjection
```

> &#128270; Use `bash waf-logs.sh -f` in a second terminal to follow the rule hits while trying the Juice Shop in the browser.

Confirm by pressing `CHECK`{{}}
