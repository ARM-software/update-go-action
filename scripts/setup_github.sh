#!/bin/bash
# Copyright (C) 2020 Arm Ltd. All rights reserved.
#
# The aim of this script is to provide a generic approach to
# enable private repository dependencies to be downloaded by Go modules.
go env -w GOPRIVATE=github.com/Arm-Debug
git config --global url."https://${GIT_TOKEN}:x-oauth-basic@github.com/Arm-Debug".insteadOf "https://github.com/Arm-Debug"
