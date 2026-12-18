<!--
SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland

SPDX-License-Identifier: GPL-3.0-only
-->

&#127919; In this step you will:

* Learn more about cookie manipulation configuration

### Cookie manipulation configuration

> &#128270; Refer to the [cookie manipulation documentation](https://docs.united-security-providers.ch/usp-core-waap/2.2.x/configuration/cookie-manipulation/) for a complete description and the [API reference](https://docs.united-security-providers.ch/usp-core-waap/2.2.x/configuration/crd-doc/#corewaapservicespeccookiemanipulation) for all available configuration options.

Cookie manipulation is disabled by default. It is configured via `spec.cookieManipulation.configurations`, a list of named configurations each holding a list of `request` (`Cookie` request headers) and / or `response` (`Set-Cookie` response headers) cookie manipulations. A configuration is applied:

* to all routes using `spec.cookieManipulation.defaultManipulationRef` (as done in this scenario)
* to a specific route using `spec.routes[].cookieManipulationRef`, overriding the default for this route

```yaml
spec:
  cookieManipulation:
    defaultManipulationRef: harden
    configurations:
      - name: harden
        response:
          - name: sessionId
            action: MODIFY_ATTRIBUTES_IF_COOKIE_PRESENT
            attributes:
              - name: SameSite
                value: Strict
                action: OVERWRITE_IF_EXISTS_OR_ADD
      - name: legacy
        logOnly: true
        response:
          - name: sessionId
            action: MODIFY_ATTRIBUTES_IF_COOKIE_PRESENT
            attributes:
              - name: SameSite
                value: Lax
                action: OVERWRITE_IF_EXISTS_OR_ADD
  routes:
    - match:
        path: /legacy
        pathType: PREFIX
      cookieManipulationRef: legacy
      backend:
        # ...
```

Each configuration can be set to log only mode using `logOnly: true` (defaults to `false`), logging the cookie manipulations without applying them, which helps to evaluate the impact on an application prior to enforcing them.

### Actions

Each cookie manipulation consists of a cookie `name`, an `action` and a `value` (required for all actions except `REMOVE` and `MODIFY_ATTRIBUTES_IF_COOKIE_PRESENT`):

| Action | Description |
|--------|-------------|
| `ADD_IF_ABSENT` | add the cookie only if no cookie with the same name is present |
| `OVERWRITE_IF_EXISTS` | replace the cookie value only if the cookie exists |
| `OVERWRITE_IF_EXISTS_OR_ADD` | replace the cookie value if the cookie exists, otherwise add it |
| `REMOVE` | remove all cookies with the given name |
| `MODIFY_ATTRIBUTES_IF_COOKIE_PRESENT` | response only: keep the cookie value but modify its `attributes` |

Attributes (i.e. `HttpOnly`, `Secure`, `SameSite`, `Max-Age`, `Path`, `Domain`) are manipulated using the same actions (except `MODIFY_ATTRIBUTES_IF_COOKIE_PRESENT`), i.e. `REMOVE` removes an attribute like `Domain` set by the backend.

> &#128270; Cookies are HTTP headers too, but use the dedicated cookie manipulation instead of [header manipulation](https://docs.united-security-providers.ch/usp-core-waap/2.2.x/configuration/header-manipulation/) to manipulate single cookies or attributes without affecting other cookies sent within the same header.
