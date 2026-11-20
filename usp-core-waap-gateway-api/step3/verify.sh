#!/bin/bash

# SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland
#
# SPDX-License-Identifier: GPL-3.0-only

kubectl get waapcorazapolicy juiceshop -n waap-demo -o jsonpath='{.spec.crs.mode}' | grep -qx DETECT \
  && bash ~/waf-logs.sh | grep -q 942100
