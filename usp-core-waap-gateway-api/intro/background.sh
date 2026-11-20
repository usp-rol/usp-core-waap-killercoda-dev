#!/bin/bash

# SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland
#
# SPDX-License-Identifier: GPL-3.0-only

#
# intro background script log available at /var/log/killercoda/background0_std(err|out).log

source ~/.scenario_staging/shared-init.sh

##################################################
# Part 1: check access to the (non public) gateway artifacts
##################################################
check_gateway_access > /tmp/.registry_check.log 2>&1
signal_marker /tmp/.registry_checked

##################################################
# Part 2: setup backend web app (cluster internal only)
##################################################
log_info "applying backend web app..."
kubectl apply -f "${STAGING_DIR}/juiceshop.yaml" || log_error "failed to apply backend web app manifest"
kubectl rollout status deployment/juiceshop -n "${GW_DEMO_NAMESPACE}" --timeout=300s \
  || log_error "juiceshop not ready after waiting for 300s"
cp "${STAGING_DIR}/waf-logs.sh" ~
cp "${STAGING_DIR}/shared-registry-access.sh" ~/registry-access.sh
signal_marker /tmp/.backend_installed
