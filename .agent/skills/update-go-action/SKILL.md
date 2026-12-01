---
name: update-go-action
description: Use when asked how to use update-go-action, how it handles single-module or multi-module Go repositories, or how to configure custom rules for Go version updates.
---

# Update Go Action

Use this skill when the task is about consuming this repository's GitHub Action rather than modifying the action itself.

## What it does

`update-go-action` reads a Go version from a Dockerfile image tag, then updates matching version references across the repository.

It supports:

- a single root `go.mod`
- multiple `go.mod` files in subdirectories
- one or more `go.work` files

The built-in rules in `rules.json` already search recursively for `go.mod` and `go.work`.

## Minimal usage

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

## Important inputs

- `dockerfile`: required; path to the Dockerfile that contains the Go image tag
- `branch`: deprecated and ignored; use `actions/checkout` with `ref` to select the branch
- `rules`: optional; path to a custom JSON rules file that replaces the bundled rules. Copy any built-in rules you want to retain from `rules.json` into the custom file.
- `base-dir`: optional; base directory for searches and replacements
- `no-commit`: optional; update files without creating the auto-generated commit
- `token` and `private-module-prefix`: optional; enable private module access for `go mod tidy` and `go work sync`
- if the action updates files under `.github/workflows/`, the checkout token used to push the auto-generated commit must also be allowed to modify workflow files; for GitHub personal access tokens, that requires the `workflow` scope

## Behaviour summary

- Extracts `GO_FULL_VERSION`, for example `1.23.4`
- Derives `GO_SHORT_VERSION`, for example `1.23`
- Uses `GO_SHORT_VERSION` for `go.mod` and `go.work`
- Can use `GO_FULL_VERSION` for workflows, README badges, and image tags
- Runs `go mod tidy` once per changed module directory
- Runs `go work sync` once per changed workspace directory

## Where to look for details

- `README.md`: public usage and inputs
- `guides/how-it-works.md`: behaviour and execution flow
- `guides/rules.md`: custom rule format and examples
- `rules.json`: current built-in rule set
