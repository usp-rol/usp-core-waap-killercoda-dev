#!/bin/bash

# SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland
#
# SPDX-License-Identifier: GPL-3.0-only

kubectl wait gateway/gw -n waap-demo --for=condition=Programmed --timeout=5s \
  && kubectl get httproute juiceshop -n waap-demo \
  && kubectl logs deployment/juiceshop -n waap-demo | grep loginAdminChallenge
