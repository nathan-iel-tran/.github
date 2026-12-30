#!/bin/bash
set -uo pipefail

cd "$(dirname "$0")/.." || exit 2
failures=0
fx=tests/fixtures/pick-runner
errfile=$(mktemp)
trap 'rm -f "$errfile"' EXIT

pass() { echo "ok   - $1"; }
fail() { echo "FAIL - $1"; failures=$((failures + 1)); }

pick() {
  bash scripts/pick-runner.sh "$@" 2>"$errfile"
}

expect() {
  local name="$1" want="$2"
  shift 2
  local got
  got=$(pick "$@")
  if [ "$got" = "$want" ]; then pass "$name"; else fail "$name: got '$got', want '$want'"; fi
}

expect_warning() {
  local name="$1" want="$2" pattern="$3"
  shift 3
  local got
  got=$(pick "$@")
  if [ "$got" = "$want" ] && grep -q "^::warning::.*$pattern" "$errfile"; then
    pass "$name"
  else
    fail "$name: got '$got', stderr '$(cat "$errfile")'"
  fi
}

expect_quiet() {
  local name="$1" want="$2"
  shift 2
  local got
  got=$(pick "$@")
  if [ "$got" = "$want" ] && ! grep -q '::warning::' "$errfile"; then
    pass "$name"
  else
    fail "$name: got '$got', stderr '$(cat "$errfile")'"
  fi
}

NUC='["self-hosted","nuc"]'
LIGHT='["self-hosted","nuc-light"]'
OCI='["self-hosted","oci-a1"]'
RYZEN='["self-hosted","ryzen"]'
HOSTED='"ubuntu-latest"'

expect_quiet "idle nuc is picked for heavy" "$NUC" \
  --lane heavy --runners $fx/runners-nuc-idle.json --usage $fx/usage-over.json
expect "busy nuc-light and offline nuc-light are not idle for light, hosted under threshold" "$HOSTED" \
  --lane light --runners $fx/runners-nuc-idle.json --usage $fx/usage-under.json
expect_quiet "all busy and under 92% picks hosted" "$HOSTED" \
  --lane heavy --runners $fx/runners-all-busy.json --usage $fx/usage-under.json
expect_quiet "all busy and over 92% picks ryzen" "$RYZEN" \
  --lane heavy --runners $fx/runners-all-busy.json --usage $fx/usage-over.json
expect_quiet "all busy and exactly at 92% picks ryzen" "$RYZEN" \
  --lane heavy --runners $fx/runners-all-busy.json --usage $fx/usage-at.json
expect "threshold_pct input moves the cut-off" "$HOSTED" \
  --lane heavy --threshold-pct 95 --runners $fx/runners-all-busy.json --usage $fx/usage-at.json
expect "included_minutes input moves the cut-off" "$RYZEN" \
  --lane heavy --included-minutes 1000 --runners $fx/runners-all-busy.json --usage $fx/usage-under.json
expect "non-minute and non-actions usage rows are ignored" "$HOSTED" \
  --lane heavy --runners $fx/runners-all-busy.json --usage $fx/usage-under.json

expect "arm64_ok with trusted=false picks an idle oci-a1" "$OCI" \
  --lane heavy --arm64-ok true --trusted false --runners $fx/runners-oci-idle.json --usage $fx/usage-under.json
expect "arm64_ok with trusted=true never picks oci-a1" "$HOSTED" \
  --lane heavy --arm64-ok true --trusted true --runners $fx/runners-oci-idle.json --usage $fx/usage-under.json
expect "default trusted never picks oci-a1" "$HOSTED" \
  --lane heavy --arm64-ok true --runners $fx/runners-oci-idle.json --usage $fx/usage-under.json
expect "trusted=false without arm64_ok never picks oci-a1" "$HOSTED" \
  --lane heavy --trusted false --runners $fx/runners-oci-idle.json --usage $fx/usage-under.json
expect "idle lane runner beats idle oci-a1" "$NUC" \
  --lane heavy --arm64-ok true --trusted false --runners $fx/runners-nuc-idle.json --usage $fx/usage-under.json
expect "busy oci-a1 is not picked" "$HOSTED" \
  --lane heavy --arm64-ok true --trusted false --runners $fx/runners-all-busy.json --usage $fx/usage-under.json

expect_warning "token missing falls back to the heavy label" "$NUC" "RUNNER_ROUTER_TOKEN" \
  --lane heavy --runners-error "RUNNER_ROUTER_TOKEN is not set" --usage-error "RUNNER_ROUTER_TOKEN is not set"
expect_warning "token missing falls back to the light label" "$LIGHT" "RUNNER_ROUTER_TOKEN" \
  --lane light --runners-error "RUNNER_ROUTER_TOKEN is not set" --usage-error "RUNNER_ROUTER_TOKEN is not set"
expect_warning "runner list API error falls back with a warning" "$NUC" "HTTP 403" \
  --lane heavy --runners-error "runner list failed: HTTP 403" --usage $fx/usage-under.json
expect_warning "billing API error with no idle runner falls back with a warning" "$NUC" "HTTP 500" \
  --lane heavy --runners $fx/runners-all-busy.json --usage-error "billing usage failed: HTTP 500"
expect_quiet "billing API error does not matter when a runner is idle" "$NUC" \
  --lane heavy --runners $fx/runners-nuc-idle.json --usage-error "billing usage failed: HTTP 500"
expect_warning "unparseable runner list falls back with a warning" "$NUC" "runner list" \
  --lane heavy --runners tests/test-pick-runner.sh --usage $fx/usage-under.json
expect_warning "unparseable billing JSON falls back with a warning" "$NUC" "billing" \
  --lane heavy --runners $fx/runners-all-busy.json --usage tests/test-pick-runner.sh
expect_warning "missing runner file falls back with a warning" "$LIGHT" "runner list" \
  --lane light --runners /nonexistent/runners.json --usage $fx/usage-under.json
expect_warning "truncated runner list warns" "$NUC" "truncated" \
  --lane heavy --runners $fx/runners-truncated.json --usage $fx/usage-under.json

no_jq_dir=$(mktemp -d)
got=$(PATH="$no_jq_dir" /bin/bash scripts/pick-runner.sh --lane heavy --runners $fx/runners-nuc-idle.json --usage $fx/usage-under.json 2>"$errfile")
if [ "$got" = "$NUC" ] && grep -q '^::warning::.*jq' "$errfile"; then
  pass "missing jq falls back with a warning"
else
  fail "missing jq: got '$got', stderr '$(cat "$errfile")'"
fi
rmdir "$no_jq_dir"

if bash scripts/pick-runner.sh --lane bogus --runners $fx/runners-nuc-idle.json --usage $fx/usage-under.json >/dev/null 2>&1; then
  fail "invalid lane exits non-zero"
else
  pass "invalid lane exits non-zero"
fi

wf=.github/workflows/pick-runner.yml
if grep -qxF '          for f in pick-runner.sh; do' "$wf" && grep -qF '.pick-runner/scripts/pick-runner.sh' "$wf"; then
  pass "workflow fetches exactly pick-runner.sh and runs it"
else
  fail "workflow fetches exactly pick-runner.sh and runs it"
fi
if grep -qF 'runs-on: ["self-hosted", "nuc-light"]' "$wf"; then
  pass "pick job runs on the nuc-light runner"
else
  fail "pick job runs on the nuc-light runner"
fi
if grep -Eq '^[^#]*(source|\. )[^|]*scripts/' scripts/pick-runner.sh; then
  fail "pick-runner.sh references no sibling script"
else
  pass "pick-runner.sh references no sibling script"
fi

[ "$failures" -eq 0 ] && echo "all passed" || { echo "$failures failed"; exit 1; }
