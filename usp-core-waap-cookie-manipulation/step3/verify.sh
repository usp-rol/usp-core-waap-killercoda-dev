#!/bin/bash

# SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland
#
# SPDX-License-Identifier: GPL-3.0-only

curl -s -b "_ga=GA1.1.1234567890.1765700000; debug=true" http://127.0.0.1:30090/cookies \
  | jq -e '(.cookies | has("_ga") | not) and .cookies.debug == "false"' > /dev/null
