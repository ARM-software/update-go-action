#!/usr/bin/env bash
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

  # Inputs from action.yml
  INPUT_DOCKERFILE="$dockerfile"
  INPUT_BASE_DIR="$base_dir"
  INPUT_NO_COMMIT="$no_commit"
  INPUT_RULES="$rules"
  INPUT_TOKEN="$token"

  # Step: Set short and long versions
  GO_FULL_VERSION=$(grep -m 1 -o '\(\(golang\)\|\(goreleaser-cross\)\):v\?[0-9.]*' "$INPUT_BASE_DIR/$INPUT_DOCKERFILE" | cut -d ":" -f2 | sed 's/^v//g')
  GO_SHORT_VERSION=$(echo "$GO_FULL_VERSION" | sed 's/\.[^.]*$//')

  # Step: Set rules file
  if [[ -z "$INPUT_RULES" ]] ; then
    RULES="$GITHUB_ACTION_PATH/rules.json"
  else
    RULES="$INPUT_RULES"
  fi

  # Step: Set access to private repositories
  if [[ -n "$INPUT_TOKEN" ]] ; then
    go env -w GOPRIVATE=github.com/Arm-Debug
    git config --global url."https://${INPUT_TOKEN}:x-oauth-basic@github.com/Arm-Debug".insteadOf "https://github.com/Arm-Debug"
  fi

  # Step: Make replacements
  CHANGES=""
  TIDY_DIRS=()
  WORK_DIRS=()

  contains_dir() {
    local needle="$1"
    shift

    local dir
    for dir in "$@"; do
      if [ "$dir" = "$needle" ] ; then
        return 0
      fi
    done

    return 1
  }

  while read rule; do

    DIRECTORY=$(echo $rule | jq '.directory')
    DIRECTORY="${DIRECTORY%\"}"
    DIRECTORY="${DIRECTORY#\"}"
    DIRECTORY="$INPUT_BASE_DIR/$DIRECTORY"

    # If we have NOT set "find_recursive": true then we set the max depth for find to be the current directory
    FIND_ARGS=""
    if [ -z "$(echo $rule | jq 'select(.find_recursive==true)')" ] ; then
      FIND_ARGS="-maxdepth 1"
    fi

    # We extract the relevant fields from the JSON and strip the leading and trailing "
    FILE=$(echo $rule | jq '.file')
    FILE="${FILE%\"}"
    FILE="${FILE#\"}"

    FIND=$(echo $rule | jq '.find')
    FIND="${FIND%\"}"
    FIND="${FIND#\"}"

    # In the case of "replace", we also replace the go versions with the values from the first step
    REPLACE=$(echo $rule | jq '.replace')
    REPLACE=$(echo $REPLACE | sed -e "s/GO_SHORT_VERSION/${GO_SHORT_VERSION}/g" -e "s/GO_FULL_VERSION/${GO_FULL_VERSION}/g")
    REPLACE="${REPLACE%\"}"
    REPLACE="${REPLACE#\"}"

    # If the directory doesn't exist or the file is not in the directory then we can skip sed.
    # This prevents errors from sed to do with files not existing (no '2> /dev/null' so we can catch other errors)
    if [ -d "$DIRECTORY" ] && ! [ -z "$(find "$DIRECTORY" -name "$FILE")" ] ; then
      FILES=$(find "$DIRECTORY" $FIND_ARGS -name "$FILE")
      sed -i -e "s/$FIND/$REPLACE/g" $FILES

      CHANGES="$CHANGES $(git diff --name-only $FILES | tr '\n' ' ')"

      if [ "$(echo $rule | jq 'select(.go_mod_tidy==true)')" ] ; then
        for f in $FILES
        do
          DIR=$(dirname $f)

          if [ "$FILE" = "go.work" ] ; then
            if ! contains_dir "$DIR" "${WORK_DIRS[@]}" ; then
              WORK_DIRS+=("$DIR")
            fi
          else
            if ! contains_dir "$DIR" "${TIDY_DIRS[@]}" ; then
              TIDY_DIRS+=("$DIR")
            fi
          fi
        done
      fi
    fi
  done <<< $(jq -c '.[]' $RULES)

  for DIR in "${TIDY_DIRS[@]}"
  do
    echo "Removing go.sum and running 'go mod tidy' in $DIR"
    (
      cd "$DIR"
      rm -f go.sum
      go mod tidy
    )

    CHANGES="$CHANGES $(git diff --name-only "$DIR" | tr '\n' ' ')"
  done

  for DIR in "${WORK_DIRS[@]}"
  do
    echo "Running 'go work sync' in $DIR"
    (
      cd "$DIR"
      go work sync
    )

    CHANGES="$CHANGES $(git diff --name-only "$DIR" | tr '\n' ' ')"
  done

  CHANGES="${CHANGES%[[:space:]]}"
  CHANGES="${CHANGES#[[:space:]]}"

  # Step: Commit changes (skipped in test harness)
  if [[ "$INPUT_NO_COMMIT" != "true" && -n "$CHANGES" ]] ; then
    echo "Commit step skipped in local tests (CHANGES=$CHANGES)"
  fi
}

run_action_allow_failure() {
  set +e
  ( set -e; run_action "$@" )
  local status=$?
  set -e
  return $status
}

check_diff() {
  local name="$1"
  local expected="$2"

  echo "Test: $name"
  local actual
  actual=$(git diff -U0 testing | grep '^[+-]' | grep -Ev '^(--- a/|\+\+\+ b/)')
  if ! [[ "$actual" == "$expected" ]] ; then
    echo [FAILED]
    echo "> expected: $expected"
    echo "> actual:   $actual"
    exit 1
  else
    echo [PASSED]
  fi
}

# Test: gomod (continue-on-error: true)
if ! run_action_allow_failure "../Dockerfile" "testing/test_gomod" "true"; then
  echo "Action failed (continue-on-error: true)"
fi
check_diff "gomod" $'-go 1.16\n+go 1.18'

git stash

# Test: README
run_action "../Dockerfile" "testing/test_readme" "true"
check_diff "README" $'-go-v1.16.7\n+go-v1.18.7'

git stash

# Test: circleci
run_action "../Dockerfile" "testing/test_circleci" "true"
check_diff "README" $'-golang:1.15.2\n+golang:1.18.7'

git stash

# Test: gomod multiple (continue-on-error: true)
if ! run_action_allow_failure "../Dockerfile" "testing/test_gomod_multiple" "true"; then
  echo "Action failed (continue-on-error: true)"
fi
check_diff "gomod multiple" $'-go 1.16\n+go 1.18\n-go 1.15\n+go 1.18'

git stash

# Test: github actions
run_action "../Dockerfile" "testing/test_gh_action" "true"
check_diff "github actions" $'-go_version: "1.14.6"\n+go_version: "1.18.7"'

git stash

# Test: release yaml
run_action "../Dockerfile" "testing/test_release" "true"
check_diff "release yaml" $'-x-default-go-version: &x-default-go-version "1.14.6"\n+x-default-go-version: &x-default-go-version "1.18.7"'

git stash

# Test: goreleaser dockerfile
run_action "../Dockerfile.goreleaser" "testing/test_goreleaser_dockerfile" "true"
check_diff "goreleaser dockerfile" $'-go 1.16\n+go 1.21'

git stash

# Test: go workspace
if ! run_action_allow_failure "../Dockerfile" "testing/test_gowork" "true"; then
  echo "Action failed (continue-on-error: true)"
fi
check_diff "go workspace" $'-go 1.16\n+go 1.18\n-go 1.16\n+go 1.18\n-go 1.15\n+go 1.18'

git stash
