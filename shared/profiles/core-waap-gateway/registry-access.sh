#!/bin/bash

# SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland
#
# SPDX-License-Identifier: GPL-3.0-only

# source of truth: shared/profiles/core-waap-gateway/registry-access.sh (copied into scenario assets by tools/sync-shared.sh)
#
# usage: bash registry-access.sh
# checks access to the gateway artifacts and, if missing, asks for credentials (stored in ~/registry.env) until it works

source ~/.scenario_staging/shared-init.sh

check_gateway_access
rc=$?
# rc 2: artifacts not found, credentials do not help
while [ $rc = 1 ]; do
  echo
  read -rp "Registry user (empty to abort): " user || exit 1
  [ -n "${user}" ] || exit 1
  read -rsp "Registry password: " password || exit 1
  echo
  printf 'GW_REGISTRY_USER=%q\nGW_REGISTRY_PASSWORD=%q\n' "${user}" "${password}" > "${GW_REGISTRY_ENV_FILE}"
  chmod 600 "${GW_REGISTRY_ENV_FILE}"
  echo
  check_gateway_access
  rc=$?
done
exit $rc
