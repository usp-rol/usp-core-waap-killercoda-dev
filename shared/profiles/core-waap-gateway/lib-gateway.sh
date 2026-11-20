#!/bin/bash

# SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland
#
# SPDX-License-Identifier: GPL-3.0-only

# source of truth: shared/profiles/core-waap-gateway/lib-gateway.sh (copied into scenario assets by tools/sync-shared.sh)

MANIFEST_ACCEPT="application/vnd.oci.image.index.v1+json,application/vnd.oci.image.manifest.v1+json,application/vnd.docker.distribution.manifest.list.v2+json,application/vnd.docker.distribution.manifest.v2+json"

# load_registry_credentials : GW_REGISTRY_USER/GW_REGISTRY_PASSWORD from ~/registry.env (if present) or the environment
load_registry_credentials() {
  if [ -f "${GW_REGISTRY_ENV_FILE}" ]; then
    source "${GW_REGISTRY_ENV_FILE}"
  fi
  export GW_REGISTRY_USER GW_REGISTRY_PASSWORD
}

# check_artifact_pullable <registry> <repository> <tag> : manifest readable via registry v2 api (images and oci helm charts)
# returns 0 if pullable, 2 if not found (wrong repository/tag), 1 otherwise (no access, registry not reachable)
check_artifact_pullable() {
  local registry=$1 repo=$2 tag=$3 url challenge realm service token code
  local auth=()
  [ -n "${GW_REGISTRY_USER:-}" ] && auth=(-u "${GW_REGISTRY_USER}:${GW_REGISTRY_PASSWORD:-}")
  url="https://${registry}/v2/${repo}/manifests/${tag}"
  challenge=$(curl -sI --max-time 20 -H "Accept: ${MANIFEST_ACCEPT}" "${url}" | tr -d '\r' \
    | sed -n 's/^[Ww][Ww][Ww]-[Aa]uthenticate: *[Bb]earer *//p')
  if [ -z "${challenge}" ]; then
    code=$(curl -s -o /dev/null -w '%{http_code}' -I --max-time 20 "${auth[@]}" -H "Accept: ${MANIFEST_ACCEPT}" "${url}")
  else
    # docker token flow: exchange the credentials for a pull token of the repository
    realm=$(sed -n 's/.*realm="\([^"]*\)".*/\1/p' <<< "${challenge}")
    service=$(sed -n 's/.*service="\([^"]*\)".*/\1/p' <<< "${challenge}")
    token=$(curl -s --max-time 20 "${auth[@]}" -G "${realm}" --data-urlencode "service=${service}" \
      --data-urlencode "scope=repository:${repo}:pull" | jq -r '.token // .access_token // empty' 2> /dev/null)
    [ -n "${token}" ] || return 1
    code=$(curl -s -o /dev/null -w '%{http_code}' -I --max-time 20 -H "Authorization: Bearer ${token}" \
      -H "Accept: ${MANIFEST_ACCEPT}" "${url}")
  fi
  case "${code}" in
    200) return 0 ;;
    404) return 2 ;;
    *) return 1 ;;
  esac
}

# check_image_pullable <registry/repository:tag>
check_image_pullable() {
  local ref=$1 rest
  rest=${ref#*/}
  check_artifact_pullable "${ref%%/*}" "${rest%:*}" "${rest##*:}"
}

# check_gateway_access : verify the gateway images and helm chart can be pulled, explain how to get access otherwise
# returns 0 if pullable, 2 if only not found (wrong GW_* settings), 1 otherwise (no access)
check_gateway_access() {
  local failed=() missing=() item rc
  load_registry_credentials
  rm -f /tmp/.registry_ok /tmp/.registry_denied
  check_image_pullable "${GW_PROXY_IMAGE}"; rc=$?
  [ $rc = 1 ] && failed+=("${GW_PROXY_IMAGE} (core waap proxy image)")
  [ $rc = 2 ] && missing+=("${GW_PROXY_IMAGE} (core waap proxy image, GW_PROXY_IMAGE)")
  check_image_pullable "${GW_EXTENSION_SERVER_IMAGE}"; rc=$?
  [ $rc = 1 ] && failed+=("${GW_EXTENSION_SERVER_IMAGE} (extension server image)")
  [ $rc = 2 ] && missing+=("${GW_EXTENSION_SERVER_IMAGE} (extension server image, GW_EXTENSION_SERVER_IMAGE)")
  check_artifact_pullable "${GW_REGISTRY}" "${GW_HELM_CHART}" "${GW_HELM_VERSION}"; rc=$?
  [ $rc = 1 ] && failed+=("oci://${GW_REGISTRY}/${GW_HELM_CHART}:${GW_HELM_VERSION} (helm chart)")
  [ $rc = 2 ] && missing+=("oci://${GW_REGISTRY}/${GW_HELM_CHART}:${GW_HELM_VERSION} (helm chart, GW_HELM_CHART/GW_HELM_VERSION)")
  if [ ${#failed[@]} -eq 0 ] && [ ${#missing[@]} -eq 0 ]; then
    touch /tmp/.registry_ok
    echo "Registry access OK: USP Core WAAP Gateway artifacts can be pulled from ${GW_REGISTRY} (user ${GW_REGISTRY_USER:-anonymous})"
    return 0
  fi
  touch /tmp/.registry_denied
  echo "!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!"
  if [ ${#missing[@]} -gt 0 ]; then
    echo "!!! USP Core WAAP Gateway artifacts not found in ${GW_REGISTRY} (check the GW_* settings):"
    for item in "${missing[@]}"; do
      echo "!!!   - ${item}"
    done
    echo "!!!"
  fi
  if [ ${#failed[@]} -gt 0 ]; then
    echo "!!! No access to the USP Core WAAP Gateway artifacts (user: ${GW_REGISTRY_USER:-anonymous}):"
    for item in "${failed[@]}"; do
      echo "!!!   - ${item}"
    done
    echo "!!!"
    echo "!!! There are no public demo images of the USP Core WAAP Gateway. To acquire"
    echo "!!! temporary access credentials, get in touch via ${GW_CONTACT}"
    echo "!!! and enter them using: bash registry-access.sh"
  fi
  echo "!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!"
  [ ${#failed[@]} -gt 0 ] && return 1
  return 2
}

# apply_gw_pull_secret <namespace...> : create namespace (if missing) and registry pull secret
apply_gw_pull_secret() {
  local ns
  for ns in "$@"; do
    kubectl create namespace "${ns}" --dry-run=client -o yaml | kubectl apply -f - \
      || log_error "failed to create namespace ${ns}"
    kubectl create secret docker-registry "${GW_PULL_SECRET_NAME}" -n "${ns}" \
      --docker-server="${GW_REGISTRY}" \
      --docker-username="${GW_REGISTRY_USER}" \
      --docker-password="${GW_REGISTRY_PASSWORD}" \
      --dry-run=client -o yaml | kubectl apply -f - \
      || log_error "failed to apply image pull secret in namespace ${ns}"
  done
}

# install_gateway : install envoy gateway with the usp waap extension server (helm chart incl. gateway api and waap CRDs)
install_gateway() {
  load_registry_credentials
  log_info "login to helm registry..."
  printf '%s' "${GW_REGISTRY_PASSWORD}" | helm registry login "${GW_REGISTRY}" --username "${GW_REGISTRY_USER}" --password-stdin \
    || log_error "failed to login to helm registry ${GW_REGISTRY} with user ${GW_REGISTRY_USER}"
  apply_gw_pull_secret "${GW_NAMESPACE}"
  log_info "install envoy gateway and waap extension server via helm chart version ${GW_HELM_VERSION}..."
  helm install waap "oci://${GW_REGISTRY}/${GW_HELM_CHART}" \
    --version "${GW_HELM_VERSION}" \
    --namespace "${GW_NAMESPACE}" \
    --set-string "deployment.image.repository=${GW_EXTENSION_SERVER_IMAGE%:*}" \
    --set-string "deployment.image.tag=${GW_EXTENSION_SERVER_IMAGE##*:}" \
    --set-string "deployment.image.pullSecrets[0].name=${GW_PULL_SECRET_NAME}" \
    --set-string "envoy-gateway.global.images.envoyProxy.image=${GW_PROXY_IMAGE}" \
    --wait --timeout 10m \
    || { log_error "failed to install chart ${GW_HELM_CHART} version ${GW_HELM_VERSION}"; return 1; }
  kubectl wait crd/waapcorazapolicies.waap.u-s-p.ch crd/gateways.gateway.networking.k8s.io --for=condition=Established --timeout=120s \
    || log_error "gateway api / waap CRDs not established after waiting for 120s"
  kubectl wait deployment --all -n "${GW_NAMESPACE}" --for=condition=Available --timeout=300s \
    || { log_error "envoy gateway / waap extension server not available after waiting for 300s"; return 1; }
  log_info "envoy gateway and waap extension server setup finished"
}

# render_to_home <file...> : copy staged manifests into the user home directory, substituting the GW_* settings
# shellcheck disable=SC2016 # envsubst variable list
render_to_home() {
  local f
  for f in "$@"; do
    envsubst '${GW_PROXY_IMAGE} ${GW_PULL_SECRET_NAME} ${GW_NAMESPACE} ${GW_DEMO_NAMESPACE} ${GW_NODEPORT} ${GW_HOSTNAME}' \
      < "${STAGING_DIR}/${f}" > ~/"${f}" || log_error "failed to render ${f} to user home"
  done
}
