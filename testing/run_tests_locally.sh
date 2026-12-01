#!/usr/bin/env bash
##
## Copyright (C) 2020-2026 Arm Limited or its affiliates and Contributors. All rights reserved.
## SPDX-License-Identifier: Apache-2.0
##
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

GITHUB_ACTION_PATH="$ROOT_DIR"

require_tool() {
  local tool="$1"
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "Missing required tool: $tool" >&2
    exit 1
  fi
}

require_tool jq
require_tool git
require_tool go

run_action() {
  local dockerfile="$1"
  local base_dir="$2"
  local no_commit="${3:-true}"
  local rules="${4:-}"
  local token="${5:-}"
  local private_module_prefix="${6:-}"

  INPUT_DOCKERFILE="$dockerfile"
  INPUT_BASE_DIR="$base_dir"
  INPUT_NO_COMMIT="$no_commit"
  INPUT_RULES="$rules"
  INPUT_TOKEN="$token"
  INPUT_PRIVATE_MODULE_PREFIX="$private_module_prefix"

  GO_FULL_VERSION=$(grep -m 1 -o '\(\(golang\)\|\(goreleaser-cross\)\):v\?[0-9.]*' "$INPUT_BASE_DIR/$INPUT_DOCKERFILE" | cut -d ':' -f2)
  GO_FULL_VERSION="${GO_FULL_VERSION#v}"
  GO_SHORT_VERSION="${GO_FULL_VERSION%.*}"

  if [[ -z "$INPUT_RULES" ]]; then
    RULES="$GITHUB_ACTION_PATH/rules.json"
  else
    RULES="$INPUT_RULES"
  fi

  if [[ -n "$INPUT_TOKEN" && -n "$INPUT_PRIVATE_MODULE_PREFIX" ]]; then
    go env -w "GOPRIVATE=${INPUT_PRIVATE_MODULE_PREFIX}"
    git config --global url."https://x-access-token:${INPUT_TOKEN}@${INPUT_PRIVATE_MODULE_PREFIX}".insteadOf "https://${INPUT_PRIVATE_MODULE_PREFIX}"
  fi

  CHANGES=""
  TIDY_DIRS=()
  WORK_DIRS=()

  contains_dir() {
    local needle="$1"
    shift

    local dir
    for dir in "$@"; do
      if [[ "$dir" == "$needle" ]]; then
        return 0
      fi
    done

    return 1
  }

  while IFS= read -r rule; do
    DIRECTORY=$(jq -r '.directory' <<< "$rule")
    DIRECTORY="$INPUT_BASE_DIR/$DIRECTORY"

    FIND_ARGS=()
    if ! jq -e '.find_recursive==true' >/dev/null <<< "$rule"; then
      FIND_ARGS=(-maxdepth 1)
    fi

    FILE=$(jq -r '.file' <<< "$rule")
    FIND=$(jq -r '.find' <<< "$rule")
    REPLACE=$(jq -r '.replace' <<< "$rule")
    REPLACE="${REPLACE//GO_SHORT_VERSION/$GO_SHORT_VERSION}"
    REPLACE="${REPLACE//GO_FULL_VERSION/$GO_FULL_VERSION}"

    if [[ ! -d "$DIRECTORY" ]]; then
      continue
    fi

    FILES=()
    while IFS= read -r found_file; do
      FILES+=("$found_file")
    done < <(find "$DIRECTORY" "${FIND_ARGS[@]}" -name "$FILE")
    if (( ${#FILES[@]} == 0 )); then
      continue
    fi

    sed -i -e "s/$FIND/$REPLACE/g" "${FILES[@]}"
    CHANGES="$CHANGES $(git diff --name-only -- "${FILES[@]}" | tr '\n' ' ')"

    if jq -e '.go_mod_tidy==true' >/dev/null <<< "$rule"; then
      for f in "${FILES[@]}"; do
        DIR=$(dirname "$f")

        if [[ "$FILE" == "go.work" ]]; then
          if ! contains_dir "$DIR" "${WORK_DIRS[@]}"; then
            WORK_DIRS+=("$DIR")
          fi
        else
          if ! contains_dir "$DIR" "${TIDY_DIRS[@]}"; then
            TIDY_DIRS+=("$DIR")
          fi
        fi
      done
    fi
  done < <(jq -c '.[]' "$RULES")

  for DIR in "${TIDY_DIRS[@]}"; do
    echo "Removing go.sum and running 'go mod tidy' in $DIR"
    (
      cd "$DIR" || exit 1
      rm -f go.sum
      go mod tidy
    )

    CHANGES="$CHANGES $(git diff --name-only "$DIR" | tr '\n' ' ')"
  done

  for DIR in "${WORK_DIRS[@]}"; do
    echo "Running 'go work sync' in $DIR"
    (
      cd "$DIR" || exit 1
      go work sync
    )

    CHANGES="$CHANGES $(git diff --name-only "$DIR" | tr '\n' ' ')"
  done

  CHANGES="${CHANGES%[[:space:]]}"
  CHANGES="${CHANGES#[[:space:]]}"

  if [[ "$INPUT_NO_COMMIT" != "true" && -n "$CHANGES" ]]; then
    echo "Commit step skipped in local tests (CHANGES=$CHANGES)"
  fi
}

run_action_allow_failure() {
  set +e
  ( set -e; run_action "$@" )
  local status=$?
  set -e
  return "$status"
}

check_diff() {
  local name="$1"
  local expected="$2"

  echo "Test: $name"
  local actual
  actual=$(git diff -U0 testing | grep '^[+-]' | grep -Ev '^(--- a/|\+\+\+ b/)')
  if ! [[ "$actual" == "$expected" ]]; then
    echo "[FAILED]"
    echo "> expected: $expected"
    echo "> actual:   $actual"
    exit 1
  else
    echo "[PASSED]"
  fi
}

if ! run_action_allow_failure "../Dockerfile" "testing/test_gomod" "true"; then
  echo "Action failed (continue-on-error: true)"
fi
check_diff "gomod" $'-go 1.16\n+go 1.18'

git stash

run_action "../Dockerfile" "testing/test_readme" "true"
check_diff "README" $'-go-v1.16.7\n+go-v1.18.7'

git stash

run_action "../Dockerfile" "testing/test_circleci" "true"
check_diff "README" $'-golang:1.15.2\n+golang:1.18.7'

git stash

if ! run_action_allow_failure "../Dockerfile" "testing/test_gomod_multiple" "true"; then
  echo "Action failed (continue-on-error: true)"
fi
check_diff "gomod multiple" $'-go 1.16\n+go 1.18\n-go 1.15\n+go 1.18'

git stash

run_action "../Dockerfile" "testing/test_gh_action" "true"
check_diff "github actions" $'-go_version: "1.14.6"\n+go_version: "1.18.7"\n-go_version: "1.14.6"\n+go_version: "1.18.7"'

git stash

run_action "../Dockerfile" "testing/test_release" "true"
check_diff "release yaml" $'-x-default-go-version: &x-default-go-version "1.14.6"\n+x-default-go-version: &x-default-go-version "1.18.7"'

git stash

run_action "../Dockerfile.goreleaser" "testing/test_goreleaser_dockerfile" "true"
check_diff "goreleaser dockerfile" $'-go 1.16\n+go 1.21'

git stash

if ! run_action_allow_failure "../Dockerfile" "testing/test_gowork" "true"; then
  echo "Action failed (continue-on-error: true)"
fi
check_diff "go workspace" $'-go 1.16\n+go 1.18\n-go 1.16\n+go 1.18\n-go 1.15\n+go 1.18'

git stash
