#!/bin/bash

# SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland
#
# SPDX-License-Identifier: GPL-3.0-only

FILE=~/.scenario_staging/shared-foreground.sh; while ! test -f ${FILE}; do clear; sleep 0.1; done; bash ${FILE} "Checking registry access...:/tmp/.registry_checked" "Installing Juice Shop...:/tmp/.backend_installed" \
  && { echo; cat /tmp/.registry_check.log; }
