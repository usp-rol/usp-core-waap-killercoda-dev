<!--
SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland

SPDX-License-Identifier: GPL-3.0-only
-->

&#127919; In this step you will:

* Inspect the Envoy Gateway and USP WAAP extension server installation
* Create a `Gateway` and an `HTTPRoute` for the Juice Shop
* Login as Juice Shop admin using an SQL-injection (still unprotected)

### Inspect the installation

> &#8987; Wait until the console on the right side shows `*** Scenario ready ***` (the helm chart is installed in the background).

The `waap-extension-server` helm chart installs Envoy Gateway (the Gateway API controller) configured to call the USP WAAP extension server, which translates the WAAP policies into the configuration of the Envoy proxies:

```shell
kubectl get pods -n envoy-gateway-system
```{{exec}}

Besides the Gateway API resources it provides the USP WAAP custom resource definitions:

```shell
kubectl get crds | grep -E 'gateway.networking.k8s.io|waap.u-s-p.ch'
```{{exec}}

### Create the gateway

The `GatewayClass` selects Envoy Gateway as implementation, the `EnvoyProxy` lets it run the USP Core WAAP proxy image and the `Gateway` defines an HTTP listener on port 8080:

```shell
cat 00-gateway.yaml
```{{exec}}

> &#128270; The `gw-nodeport` service at the end is specific to this local setup, it makes the gateway reachable on the node-port 30080.

```shell
kubectl apply -f 00-gateway.yaml
```{{exec}}

Envoy Gateway now creates an Envoy proxy deployment for the gateway in the `envoy-gateway-system` namespace:

```shell
kubectl wait gateway/gw -n waap-demo --for=condition=Programmed --timeout=300s
kubectl wait pods -n envoy-gateway-system \
  -l gateway.envoyproxy.io/owning-gateway-name=gw \
  --for=condition=Ready --timeout=300s
```{{exec}}

### Route the Juice Shop

The `HTTPRoute` attaches to the gateway and routes all requests for the host `juiceshop.localhost` to the Juice Shop service:

```shell
cat 10-httproute.yaml
kubectl apply -f 10-httproute.yaml
kubectl wait httproute/juiceshop -n waap-demo --timeout=60s \
  --for=jsonpath='{.status.parents[0].conditions[?(@.type=="Accepted")].status}'=True
```{{exec}}

Juice Shop is now reachable through the gateway:

```shell
curl -s -o /dev/null -w '%{http_code}\n' --fail --retry 10 --retry-all-errors --retry-delay 1 \
  -H 'Host: juiceshop.localhost' http://localhost:30080/
```{{exec}}

> &#128270; On your host open [http://juiceshop.localhost:30080/](http://juiceshop.localhost:30080/) - browsers resolve `*.localhost` to the loopback address by themselves.

### Login as Juice Shop admin

Login with the email `' OR 1=1--` and any password, in the browser or with `curl`:

```shell
curl -s -H 'Host: juiceshop.localhost' -H 'Content-Type: application/json' \
  -d '{"email":"'"'"' OR 1=1--","password":"x"}' \
  http://localhost:30080/rest/user/login | jq -r .authentication.umail
```{{exec}}

You are logged in as `admin@juice-sh.op` - the SQL-injection passed the gateway unhindered.

Confirm by pressing `CHECK`{{}}
