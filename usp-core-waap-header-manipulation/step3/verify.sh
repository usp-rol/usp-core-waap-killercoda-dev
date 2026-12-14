#!/bin/bash

# SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland
#
# SPDX-License-Identifier: GPL-3.0-only

headers=$(curl -s -o /dev/null -D - http://127.0.0.1:30090/get | tr -d '\r')
echo "${headers}" | grep -qi '^x-content-type-options: nosniff$' \
  && ! echo "${headers}" | grep -qi '^access-control-allow-'
