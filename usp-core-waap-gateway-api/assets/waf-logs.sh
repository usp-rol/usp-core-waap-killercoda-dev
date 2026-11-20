#!/bin/bash

# SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland
#
# SPDX-License-Identifier: GPL-3.0-only

# usage: bash waf-logs.sh [-f]
# WAF rule hits and repeat offender blocks of the gateway proxy as "time  rule id  uri  message" (-f: follow new ones)

source ~/.scenario_staging/shared-init.sh

tail_opt="--tail=-1"
[ "${1:-}" = "-f" ] && tail_opt="--tail=0"
kubectl logs "$@" "${tail_opt}" -n "${GW_NAMESPACE}" -c envoy -l "${GW_PROXY_SELECTOR}" \
  | grep --line-buffered -E 'WAF rule triggered|rate limiting client' | grep --line-buffered -v 'Anomaly Scores' \
  | sed -uE -e 's/^\[[0-9-]+ ([0-9:]+)\.[0-9]+\].*msg="WAF rule triggered: ([^"]*)".* uri="([^"]*)".*crs\.violated_rule\.id="([0-9]*)".*/\1  \4  \3  \2/' \
            -e 's/^\[[0-9-]+ ([0-9:]+)\.[0-9]+\].*msg="rate limiting client".* client="([^"]*)" violations=([0-9]+).*/\1  repeat offender  client \2 blocked after \3 violations/'
