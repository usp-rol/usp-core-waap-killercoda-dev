<!--
SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland

SPDX-License-Identifier: GPL-3.0-only
-->

&#127919; In this step you will get access to the USP Core WAAP Gateway artifacts

### Get registry access

> &#8987; Wait until the console on the right side shows `*** Scenario ready ***`.

The gateway setup pulls the USP Core WAAP proxy image, the USP WAAP extension server image and its helm chart. These are not public: to acquire **temporary access credentials** get in touch via [development@united-security-providers.ch](mailto:development@united-security-providers.ch).

Check your access:

```shell
bash registry-access.sh
```{{exec}}

If you have no access yet, the command asks for your registry user and password (stored in `~/registry.env`) and checks again. Once it shows `Registry access OK`, confirm by pressing `CHECK`{{}}

> &#128270; Credentials and other artifact locations can also be passed when starting the scenario, i.e. `make up SCENARIO=usp-core-waap-gateway-api GW_REGISTRY_USER=<user> GW_REGISTRY_PASSWORD=<password>` (see `GW_*` in `~/.scenario_staging/shared-profile.env`).
