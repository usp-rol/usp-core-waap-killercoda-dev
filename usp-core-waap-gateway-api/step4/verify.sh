#!/bin/bash

# SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland
#
# SPDX-License-Identifier: GPL-3.0-only

LOGIN='{"email":"'"'"' OR 1=1--","password":"x"}'
kubectl get waapcorazapolicy juiceshop -n waap-demo -o jsonpath='{.spec.crs.mode}' | grep -qx BLOCK \
  && [ "$(curl -s -o /dev/null -w '%{http_code}' -H 'Host: juiceshop.localhost' -H 'Content-Type: application/json' -d "${LOGIN}" http://localhost:30080/rest/user/login)" = 403 ]
