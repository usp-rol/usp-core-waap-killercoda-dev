<!--
SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland

SPDX-License-Identifier: GPL-3.0-only
-->

### Introduction

**USP Core WAAP** serves as a crucial building block in a defense in depth strategy and mitigates the risk of exposing severe vulnerabilities. It acts as a reverse proxy in a Kubernetes cluster in front of the target web application. USP Core WAAP is a web application firewall with a broad security feature set utilizing positive and negative security policies such as [OWASP CRS](https://owasp.org/www-project-modsecurity-core-rule-set/) rules, request/response header filtering, cross-site request forgery ([CSRF](https://owasp.org/www-community/attacks/csrf)) protection, and [OpenAPI schema validation](https://openapis.org).

This scenario shows how the **header manipulation** feature can add, overwrite, or remove HTTP headers without any changes to the application itself. It works on both request headers (sent to the backend) and response headers (sent to the client). You might use it, for example, to remove an overly permissive CORS policy or to add missing security headers. Detailed information about this feature can be found in the [USP Core WAAP documentation](https://docs.united-security-providers.ch/usp-core-waap/2.2.x/configuration/header-manipulation/).

> &#128270; In this scenario [httpbin](https://github.com/postmanlabs/httpbin) is used as a backend, a simple HTTP request & response service echoing the received request headers and returning response headers on demand.

**Now, let's get started!**

### Conventions

Throughout the scenario, the following conventions are used:

> &#10071; Important information

> &#128270; Additional details

> &#8987; Wait for a condition prior to continue
