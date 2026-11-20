#!/bin/bash

# SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland
#
# SPDX-License-Identifier: GPL-3.0-only

# as killercoda flags a step-background script after 10+ secs, the installation runs detached
(
  exec > /var/log/killercoda/background_step2_install_stdout.log 2> /var/log/killercoda/background_step2_install_stderr.log
  source ~/.scenario_staging/shared-init.sh
  if install_gateway; then
    render_to_home 00-gateway.yaml 10-httproute.yaml 20-coraza-detect.yaml 21-coraza-block.yaml 30-repeat-offender.yaml
  else
    touch /tmp/.gateway_install_failed
  fi
  signal_marker /tmp/.gateway_installed
) &
exit 0
