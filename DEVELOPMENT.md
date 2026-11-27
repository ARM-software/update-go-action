<!--
Copyright (C) 2020-2026 Arm Limited or its affiliates and Contributors. All rights reserved.
SPDX-License-Identifier: Apache-2.0
-->
# Development and Testing

## Local testing

The repository includes a local test harness for the action:

```bash
bash testing/run_tests_locally.sh
```

Required tools:

- `bash`
- `git`
- `go`
- `jq`

# Dependency upgrades

For dependency upgrades, dependabot is relied upon and news files are auto-generated in order to document such change. 

# Releasing

## Release Types

The CI supports three release flows:

- `development` for snapshot releases
- `release` for stable releases
- `beta` for pre-releases


|   Type      |   Purpose   | Version Number Format | GitHub Release | News Files Deleted |
|-------------|-------------|-----------------------|:--------------:|:------------------:|
| Release     | General Availability | `<minor>.<major>.<patch>`                            | Yes | Yes |
| Beta        | Integration Testing  | `<minor>.<major>.<patch>-beta.<commit number>`       | Yes | No  |
| Development | Development Testing  | `<minor>.<major>.<patch>-dev+<git hash>`             | No  | No  |

> :warning: releases can be made from any branches but
> it is recommended that they are only made from the `main` branch.

### Release workflow

1. Navigate to the [GitHub Actions](https://github.com/ARM-software/update-go-action/actions/workflows/release.yml) page.
2. Select the **Run Workflow** button and type which kind of release you would like to make (i.e. release, beta or development).

### Version Numbers

The version number will be automatically calculated, based on the news files.

## Detecting secrets

Use both of the following checks before release work or before making the repository public:

- [TruffleHog](https://github.com/trufflesecurity/trufflehog): scans git history for committed secrets.
- [CDS](https://github.com/ARMmbed/continuous-delivery-scripts)'s `cd-detect-secrets`: checks tracked files with [detect-secrets](https://github.com/Yelp/detect-secrets) against the repository baseline.

Example commands:

```bash
trufflehog git --no-update https://github.com/ARM-software/update-go-action.git
python -m pip install --upgrade 'continuous-delivery-scripts>=4.8.0'
cd-detect-secrets
```

False positives are stored in the [baseline](./.secrets.baseline), which `cd-detect-secrets` checks against when it runs.

## Baseline & False positives

To flag an individual false positive, add the comment `# pragma: allowlist secret` to the line containing the value.

To run the same secret-detection flow locally that CI uses, install [CDS](https://github.com/ARMmbed/continuous-delivery-scripts) and run `cd-detect-secrets` instead of invoking `detect-secrets scan` directly.

If on Windows, change the encoding of `.secrets.baseline` to UTF-8 and convert all `\` path separators in the file to `/`.
