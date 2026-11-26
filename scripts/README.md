<!--
Copyright (C) 2020-2026 Arm Limited or its affiliates and Contributors. All rights reserved.
SPDX-License-Identifier: Apache-2.0
-->
# Scripts

This directory contains helper scripts used by local development and CI.

Keeping shared logic here helps avoid duplicating setup steps across workflows.

Current contents:

- `setup_github.sh`: rewrites HTTPS clone URLs for a private dependency prefix so CI can fetch private Go modules with a token.
