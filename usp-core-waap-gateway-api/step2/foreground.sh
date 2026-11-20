#!/bin/bash

# SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland
#
# SPDX-License-Identifier: GPL-3.0-only

FILE=~/.scenario_staging/shared-foreground.sh; while ! test -f ${FILE}; do clear; sleep 0.1; done; bash ${FILE} "Installing Envoy Gateway and the USP WAAP extension server...:/tmp/.gateway_installed" \
  && { ! test -f /tmp/.gateway_install_failed || echo "ERROR: gateway installation did not succeed (see /var/log/killercoda/background_step2_install_*.log)!"; }
