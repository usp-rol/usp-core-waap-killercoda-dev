<!--
SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland

SPDX-License-Identifier: GPL-3.0-only
-->

&#127919; In this step you will switch the `WaapCorazaPolicy` to `BLOCK` mode

### Block attacks

The blocking policy has the same name, so applying it replaces the detecting one:

```shell
diff 20-coraza-detect.yaml 21-coraza-block.yaml
kubectl apply -f 21-coraza-block.yaml
```{{exec}}

<!-- test:exec
# local test only: wait until the policy blocks
[ "$(curl -s -o /dev/null -w '%{http_code}' -H 'Host: juiceshop.localhost' -H 'Content-Type: application/json' -d "{\"email\":\"' OR 1=1;\",\"password\":\"x\"}" http://localhost:30080/rest/user/login)" = 403 ]
-->

The SQL-injection login is now answered with `403` by the gateway:

```shell
curl -s -o /dev/null -w '%{http_code}\n' -H 'Host: juiceshop.localhost' -H 'Content-Type: application/json' \
  -d '{"email":"'"'"' OR 1=1--","password":"x"}' \
  http://localhost:30080/rest/user/login
```{{exec}}

> &#128270; In the browser the Juice Shop page shows no message as the body is empty, the browser developer tools (`F12`) show the `403`.

Normal use keeps working, i.e. logging in as `jim@juice-sh.op`:

```shell
curl -s -H 'Host: juiceshop.localhost' -H 'Content-Type: application/json' \
  -d '{"email":"jim@juice-sh.op","password":"ncc-1701"}' \
  http://localhost:30080/rest/user/login | jq -r .authentication.umail
```{{exec}}

### More attacks

SQL-injection using `UNION`, cross-site scripting and path traversal are blocked as well:

```shell
for path in \
  "rest/products/search?q=qwert%27))%20UNION%20SELECT%20id,email,password,4,5,6,7,8,9%20FROM%20Users--" \
  "rest/products/search?q=%3Ciframe%20src%3D%22javascript:alert(%60xss%60)%22%3E" \
  "ftp/..%2f..%2fetc%2fpasswd"; do
  curl -s -o /dev/null -w "%{http_code}  /${path}\n" -H 'Host: juiceshop.localhost' "http://localhost:30080/${path}"
done
bash waf-logs.sh | tail -n 10
```{{exec}}

Confirm by pressing `CHECK`{{}}
