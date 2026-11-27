<!--
Copyright (C) 2020-2026 Arm Limited or its affiliates and Contributors. All rights reserved.
SPDX-License-Identifier: Apache-2.0
-->
# update-go-action

[![Guides](https://img.shields.io/badge/Guides-GitHub%20Pages-blue?logo=github)](https://arm-software.github.io/update-go-action)
[![Licence](https://img.shields.io/badge/Licence-Apache%202.0-blue.svg)](./LICENSE)

`update-go-action` is a composite GitHub Action that updates Go version references across common repository files such as `README.md`, CI workflows, `go.mod`, and `go.work`.

Replacement behaviour is driven by `rules.json`. When a rule sets `go_mod_tidy: true`, the action runs `go mod tidy` for matched `go.mod` files and `go work sync` for matched `go.work` files after replacements complete.

The action is meant to propagate a Go version change after a repository's source Docker image has already been updated.

## What the action does

- Reads the Go version from a source Dockerfile.
- Assumes the Dockerfile has already been updated to a newer Go image, usually the official `golang` image.
- Replaces matching version strings in files described by the configured rules.
- Optionally runs `go mod tidy` or `go work sync` for matched Go module and workspace files.
- Commits the resulting changes with `stefanzweifel/git-auto-commit-action` unless `no-commit: true` is set.

## How it works

1. A repository updates its Dockerfile to a newer Go image tag.
2. The action reads the Go version from that Dockerfile.
3. The action updates other files that mention the Go version.
4. The action optionally runs `go mod tidy` and `go work sync` where configured.

For a fuller explanation, see [How the action works](./guides/how-it-works.md).

## Usage

```yaml
jobs:
  update-go:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7

      - uses: ARM-software/update-go-action@v1
        with:
          dockerfile: Dockerfile
          branch: ${{ github.ref_name }}
          message: update go version in files
          rules: ""
          base-dir: .
          no-commit: false
          commit-user-name: monty-bot
          commit-user-email: monty-bot@arm.com
```

Pin to a released tag or commit SHA in production workflows.

If your repository depends on private Go modules, also provide a token and the shared private module prefix:

```yaml
      - uses: ARM-software/update-go-action@v1
        with:
          dockerfile: Dockerfile
          token: ${{ secrets.PRIVATE_MODULES_TOKEN }}
          private-module-prefix: github.com/your-org
```

## Inputs

| Input | Required | Default | Description |
| --- | --- | --- | --- |
| `dockerfile` | Yes | N/A | Dockerfile to read the Go version from. |
| `branch` | No | `${{ github.ref_name }}` | Branch the action should run against. |
| `message` | No | `👷 Golang version updates [ci skip]` | Commit message suffix. The action prefixes it with `:sparkles: Automatic changes -> `. |
| `rules` | No | `""` | Path to a custom rules file. If empty, the action uses the repository `rules.json` bundled with the action. |
| `base-dir` | No | `.` | Base directory to run the action from. |
| `no-commit` | No | `false` | If `true`, the action updates files but does not commit them. This is mainly useful for tests. |
| `commit-user-name` | No | `monty-bot` | Git author name to use for the auto-generated commit. |
| `commit-user-email` | No | `monty-bot@arm.com` | Git author email to use for the auto-generated commit. |
| `private-module-prefix` | No | `github.com/Arm-Debug` | Shared prefix for private Go dependencies, for example `github.com/your-org`. When set together with `token`, the action uses this value for `GOPRIVATE` and for HTTPS clone URL rewriting. |
| `token` | No | N/A | Optional token for private Go dependencies. The action uses it together with `private-module-prefix`, which defaults to `github.com/Arm-Debug`, so `go mod tidy` and `go work sync` can fetch private modules under that prefix. |

## Private dependencies

The `token` and `private-module-prefix` inputs exist to support repositories whose `go.mod` or `go.work` operations need access to private modules.

If `token` is omitted, the action skips private dependency setup. If `token` is provided without overriding `private-module-prefix`, the action uses the default `github.com/Arm-Debug` prefix.

When `token` is provided, the action:

- sets `GOPRIVATE` to `private-module-prefix`
- rewrites `https://<private-module-prefix>` clone URLs to include the token

This is mainly relevant when a rule enables `go mod tidy` or `go work sync` and those commands need to resolve private dependencies.

The rewritten Git URL uses GitHub's `x-access-token` HTTPS username form:

- `https://x-access-token:<token>@github.com/owner-or-org`

References:

- [GitHub: About authentication to GitHub](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/about-authentication-to-github)
- [GitHub: Use GITHUB_TOKEN for authentication in workflows](https://docs.github.com/en/actions/security-for-github-actions/security-guides/automatic-token-authentication)

## Rules format

Each rule in `rules.json` describes where to search and what to replace. The action supports the placeholders `GO_SHORT_VERSION` and `GO_FULL_VERSION` in `replace` values.

```json
[
  {
    "directory": ".github/workflows",
    "file": "*.yml",
    "find": "go-version: .*",
    "replace": "go-version: GO_FULL_VERSION",
    "find_recursive": true
  }
]
```

## Current limitations

- Private dependency support assumes your private modules share a common prefix and are fetched via HTTPS Git URLs that can be rewritten from `https://<private-module-prefix>`.

## Project guides

- [Guides index](./guides/README.md)
- [How the action works](./guides/how-it-works.md)
- [Rules reference](./guides/rules.md)
- [Contributing guide](./CONTRIBUTING.md)
- [Development guide](./DEVELOPMENT.md)
- [Known issues](./KNOWN_ISSUES.md)
- [Changelog](./CHANGELOG.md)
- [Code of conduct](./CODE_OF_CONDUCT.md)

## License

This project is licensed under the [Apache License 2.0](./LICENSE).
