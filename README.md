<!--
Copyright (C) 2020-2026 Arm Limited or its affiliates and Contributors. All rights reserved.
SPDX-License-Identifier: Apache-2.0
-->
# update-go-action

[![Guides](https://img.shields.io/badge/Guides-GitHub%20Pages-blue?logo=github)](https://arm-software.github.io/update-go-action)
[![Licence](https://img.shields.io/badge/Licence-Apache%202.0-blue.svg)](./LICENSE)

`update-go-action` is a composite GitHub Action that updates Go version references across common repository files such as `README.md`, CI workflows, `go.mod`, and `go.work`.

It supports repositories with:

- a single Go module
- multiple `go.mod` files in subdirectories
- a `go.work` workspace with multiple modules

Replacement behaviour is driven by `rules.json`. When a rule sets `go_mod_tidy: true`, the action runs `go mod tidy` for matched `go.mod` files and `go work sync` for matched `go.work` files after replacements complete.

The action is meant to propagate a Go version change after a repository's source Docker image has already been updated.

## What the action does

- Reads the Go version from a source Dockerfile.
- Assumes the Dockerfile has already been updated to a newer Go image, usually the official `golang` image.
- Replaces matching version strings in files described by the configured rules.
- Optionally runs `go mod tidy` or `go work sync` for matched Go module and workspace files.
- Commits the resulting changes with `stefanzweifel/git-auto-commit-action` unless `no-commit: true` is set.
- Can either fail or continue when the auto-generated commit or push fails.

## Supported repository layouts

The built-in `rules.json` already covers these common layouts:

- Single-module repositories with a root `go.mod`
- Multi-module repositories with several `go.mod` files under the configured `base-dir`
- Workspace-based repositories with one or more `go.work` files under the configured `base-dir`

By default, the action searches recursively for both `go.mod` and `go.work`, updates their `go` directives to `GO_SHORT_VERSION`, then runs:

- `go mod tidy` once per changed module directory
- `go work sync` once per changed workspace directory

If your repository stores the Go version in additional files, pass a custom `rules` file. Supplying `rules` replaces the bundled rule set; copy the rules you want to retain from [`rules.json`](./rules.json) into your custom file before adding new ones.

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
          message: update go version in files
          rules: ""
          base-dir: .
          no-commit: false
          fail-on-error: true
          commit-user-name: github-actions[bot]
          commit-user-email: 41898282+github-actions[bot]@users.noreply.github.com
```

Pin to a released tag or commit SHA in production workflows.

To update and commit changes on a specific branch, check out that branch first and allow the workflow to write repository contents:

```yaml
permissions:
  contents: write

jobs:
  update-go:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
        with:
          ref: my-branch

      - uses: ARM-software/update-go-action@v1
        with:
          dockerfile: Dockerfile
```

If your rules update files under `.github/workflows/`, the token used by `actions/checkout` to push changes back must also be allowed to modify workflow files. For GitHub personal access tokens, that means including the `workflow` scope.

The action operates on the checked-out branch. Its `branch` input is deprecated and has no effect; it remains accepted for compatibility with existing v1 workflows. Use `actions/checkout`'s `ref` input instead.

The built-in rules are often enough for single-module, multi-module, and `go.work` repositories. A minimal setup looks like this:

```yaml
jobs:
  update-go:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7

      - uses: ARM-software/update-go-action@v1
        with:
          dockerfile: Dockerfile
```

If your repository needs extra replacements, copy the recursive `go.mod` and `go.work` rules from the bundled [`rules.json`](./rules.json) into your custom rules file, then add rules for the additional files. The action uses *only* the custom file when `rules` is set.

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
| `branch` | No | `${{ github.ref_name }}` | Deprecated and ignored. Use `actions/checkout`'s `ref` input to select the branch; retained for v1 compatibility. |
| `message` | No | `👷 Golang version updates [ci skip]` | Commit message suffix. The action prefixes it with `:sparkles: Automatic changes -> `. |
| `rules` | No | `""` | Path to a custom rules file. If empty, the action uses its bundled `rules.json`; a custom file replaces, rather than extends, those rules. |
| `base-dir` | No | `.` | Base directory to run the action from. |
| `no-commit` | No | `false` | If `true`, the action updates files but does not create an auto-generated commit. |
| `fail-on-error` | No | `true` | If `true`, fail the workflow when the auto-generated commit or push fails. If `false`, continue the workflow. |
| `commit-user-name` | No | `github-actions[bot]` | Git author name to use for the auto-generated commit. |
| `commit-user-email` | No | `41898282+github-actions[bot]@users.noreply.github.com` | Git author email to use for the auto-generated commit. |
| `private-module-prefix` | No | `github.com/Arm-Debug` | Shared prefix for private Go dependencies, for example `github.com/your-org`. When set together with `token`, the action uses this value for `GOPRIVATE` and for HTTPS clone URL rewriting. |
| `token` | No | N/A | Optional token for private Go dependencies. The action uses it together with `private-module-prefix`, which defaults to `github.com/Arm-Debug`, so `go mod tidy` and `go work sync` can fetch private modules under that prefix. |

## Custom rules for additional files

The built-in rules focus on common repository files. If you also need to update custom workflow files, docs, badges, or scripts, create a JSON rules file and pass it through the `rules` input. This **overrides the entire built-in rule set**: copy the entries you still need from [`rules.json`](./rules.json), including the recursive `go.mod` and `go.work` rules if you want to retain module and workspace updates, then append your new rules.

When your rules touch files under `.github/workflows/`, make sure the checkout token used to push the auto-generated commit can update workflow files as well.

Example:

```yaml
      - uses: ARM-software/update-go-action@v1
        with:
          dockerfile: Dockerfile
          rules: .github/update-go-rules.json
```

For the full format, see [Rules reference](./guides/rules.md).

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

- [Guides index](./guides/index.md)
- [How the action works](./guides/how-it-works.md)
- [Rules reference](./guides/rules.md)
- [Contributing guide](./CONTRIBUTING.md)
- [Development guide](./DEVELOPMENT.md)
- [Known issues](./KNOWN_ISSUES.md)
- [Changelog](./CHANGELOG.md)
- [Code of conduct](./CODE_OF_CONDUCT.md)

## License

This project is licensed under the [Apache License 2.0](./LICENSE).
