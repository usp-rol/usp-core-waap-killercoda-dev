#!/bin/bash

# SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland
#
# SPDX-License-Identifier: GPL-3.0-only

curl -s -o /dev/null -D - "http://127.0.0.1:30090/cookies/set?sessionId=8f14e45fceea167a" \
  | grep -i '^set-cookie: sessionId=' \
  | grep -i 'httponly' \
  | grep -qi 'samesite=strict'
