#!/bin/bash
##
## Copyright (C) 2020-2026 Arm Limited or its affiliates and Contributors. All rights reserved.
## SPDX-License-Identifier: Apache-2.0
##
set -euo pipefail

GIT_PRIVATE_PREFIX="${GIT_PRIVATE_PREFIX:-github.com/Arm-Debug}"

git config --global url."https://x-access-token:${GIT_TOKEN}@${GIT_PRIVATE_PREFIX}".insteadOf "https://${GIT_PRIVATE_PREFIX}"
