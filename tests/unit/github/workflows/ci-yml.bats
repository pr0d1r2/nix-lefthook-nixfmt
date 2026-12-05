#!/usr/bin/env bats

setup() {
  load "${BATS_LIB_PATH}/bats-support/load.bash"
  load "${BATS_LIB_PATH}/bats-assert/load.bash"

  CONFIG="$BATS_TEST_DIRNAME/../../../../.github/workflows/ci.yml"
}

@test "guardrails job calls the canonical leaf guardrails workflow" {
  run grep -c '^    uses: pr0d1r2/set-and-setting/.github/workflows/guardrails.yml@' "$CONFIG"
  assert_output "1"

  run grep '^    uses: pr0d1r2/set-and-setting/.github/workflows/guardrails.yml@' "$CONFIG"
  assert_output "    uses: pr0d1r2/set-and-setting/.github/workflows/guardrails.yml@main"
}

@test "every uses reference is a full commit SHA or the canonical leaf caller" {
  # Ports the standard's ci-lint-sha rule: every action reference is immutable,
  # except the single canonical guardrails caller, which follows main by design.
  run awk '
    /^[[:space:]]*(-[[:space:]]*)?uses:[[:space:]]*/ {
      value = $0
      sub(/^[[:space:]]*(-[[:space:]]*)?uses:[[:space:]]*/, "", value)
      sub(/[[:space:]]+#.*$/, "", value)
      sub(/^"/, "", value)
      sub(/"$/, "", value)
      sub(/^\047/, "", value)
      sub(/\047$/, "", value)
      if (value ~ /^\.\//) next
      reference = value
      sub(/^.*@/, "", reference)
      canonical = value == "pr0d1r2/set-and-setting/.github/workflows/guardrails.yml@main"
      if (!canonical && reference !~ /^[[:xdigit:]]{40}$/) {
        printf "%s:%d: uses reference must be a full 40-character commit SHA\n", FILENAME, FNR
        found = 1
      }
    }
    END { if (found) exit 1 }
  ' "$CONFIG"
  assert_success
}

@test "triggers on push to main" {
  run grep -A2 "push:" "$CONFIG"
  assert_output --partial "main"
}

@test "triggers on pull_request to main" {
  run grep -A2 "pull_request:" "$CONFIG"
  assert_output --partial "main"
}
