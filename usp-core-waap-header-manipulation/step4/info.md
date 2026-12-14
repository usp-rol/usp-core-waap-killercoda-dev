<!--
SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland

SPDX-License-Identifier: GPL-3.0-only
-->

&#127919; In this step you will:

* Learn more about header manipulation configuration

### Header manipulation configuration

> &#128270; Refer to the [header manipulation documentation](https://docs.united-security-providers.ch/usp-core-waap/2.2.x/configuration/header-manipulation/) for a complete description and the [API reference](https://docs.united-security-providers.ch/usp-core-waap/2.2.x/configuration/crd-doc/#corewaapservicespecheadermanipulation) for all available configuration options.

Header manipulation is disabled by default. It is configured via `spec.headerManipulation.configurations`, a list of named configurations each holding a list of `request` and / or `response` header manipulations. A configuration is applied to a route by referencing its name using `spec.routes[].headerManipulationRef`, which allows different manipulations per route (and the same configuration to be used by multiple routes):

```yaml
spec:
  headerManipulation:
    configurations:
      - name: web
        response:
          - name: X-Frame-Options
            value: DENY
            action: OVERWRITE_IF_EXISTS_OR_ADD
      - name: api
        request:
          - name: X-Api-Client
            value: core-waap
            action: OVERWRITE_IF_EXISTS_OR_ADD
  routes:
    - match:
        path: /api
        pathType: PREFIX
      headerManipulationRef: api
      backend:
        # ...
    - match:
        path: /
        pathType: PREFIX
      headerManipulationRef: web
      backend:
        # ...
```

### Actions

Each header manipulation consists of a header `name`, an `action` and a `value` (required for all actions except `REMOVE`):

| Action | Description |
|--------|-------------|
| `ADD_IF_ABSENT` | add the header only if it does not exist yet |
| `APPEND_IF_EXISTS_OR_ADD` | append the value if the header exists, otherwise add it |
| `OVERWRITE_IF_EXISTS` | replace the value only if the header exists |
| `OVERWRITE_IF_EXISTS_OR_ADD` | replace the value if the header exists, otherwise add it |
| `REMOVE` | remove the header |

### Interaction with other features

USP Core WAAP processes requests and responses in a fixed [processing order](https://docs.united-security-providers.ch/usp-core-waap/2.2.x/configuration/processing-order/):

* **request**: header manipulation is one of the last features executed before the request is forwarded to the backend, i.e. security features like header filtering or Coraza (CRS) inspect the request headers sent by the client, not the manipulated ones
* **response**: header manipulation is executed right after receiving the backend response, i.e. response header filtering applies to the manipulated response headers

> &#128270; To manipulate cookies (`Cookie` request headers and `Set-Cookie` response headers) use the dedicated [cookie manipulation](https://docs.united-security-providers.ch/usp-core-waap/2.2.x/configuration/cookie-manipulation/) feature allowing fine-grained control down to cookie attributes.
