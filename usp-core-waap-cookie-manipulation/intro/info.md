<!--
SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland

SPDX-License-Identifier: GPL-3.0-only
-->

### Introduction

**USP Core WAAP** serves as a crucial building block in a defense in depth strategy and mitigates the risk of exposing severe vulnerabilities. It acts as a reverse proxy in a Kubernetes cluster in front of the target web application. USP Core WAAP is a web application firewall with a broad security feature set utilizing positive and negative security policies such as [OWASP CRS](https://owasp.org/www-project-modsecurity-core-rule-set/) rules, request/response header filtering, cross-site request forgery ([CSRF](https://owasp.org/www-community/attacks/csrf)) protection, and [OpenAPI schema validation](https://openapis.org).

Cookies set by an application often lack security attributes like `HttpOnly` or `SameSite`, making them easier to steal or misuse (i.e. via cross-site scripting or cross-site request forgery). This scenario shows how **cookie manipulation** hardens cookies set by the backend (`Set-Cookie` response headers) and controls the cookies sent to the backend (`Cookie` request headers), without touching the application itself. To get more background about cookie manipulation, refer to the [USP Core WAAP documentation](https://docs.united-security-providers.ch/usp-core-waap/2.2.x/configuration/cookie-manipulation/).

> &#128270; In this scenario [httpbin](https://github.com/postmanlabs/httpbin) is used as a backend, a simple HTTP request & response service able to set cookies and echoing the received cookies.

**Now, let's get started!**

### Conventions

Throughout the scenario, the following conventions are used:

> &#10071; Important information

> &#128270; Additional details

> &#8987; Wait for a condition prior to continue
