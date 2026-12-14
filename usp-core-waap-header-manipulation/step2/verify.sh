#!/bin/bash

# SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland
#
# SPDX-License-Identifier: GPL-3.0-only

headers=$(curl -s -H "Referer: https://intranet.example.com/" http://127.0.0.1:30090/headers)
echo "${headers}" | jq -e '.headers["X-Waap-Protected"] == "true" and (.headers | has("Referer") | not)' > /dev/null
