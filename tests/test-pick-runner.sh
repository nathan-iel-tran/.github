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

expect "the pick job's own busy nuc-light runner counts as idle" "$LIGHT" \
  --lane light --self nuc-light-1 --runners $fx/runners-light-self-busy.json --usage $fx/usage-over.json
expect "another busy nuc-light runner does not count as idle" "$RYZEN" \
  --lane light --self other --runners $fx/runners-light-self-busy.json --usage $fx/usage-over.json
expect "without --self a busy nuc-light runner is busy" "$RYZEN" \
  --lane light --runners $fx/runners-light-self-busy.json --usage $fx/usage-over.json
expect "--self does not make a busy runner of another lane idle" "$RYZEN" \
  --lane heavy --self nuc-light-1 --runners $fx/runners-light-self-busy.json --usage $fx/usage-over.json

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

for bad in "-5" "." "1.2.3" "abc" ""; do
  if bash scripts/pick-runner.sh --lane heavy --threshold-pct "$bad" --runners $fx/runners-nuc-idle.json --usage $fx/usage-under.json >/dev/null 2>&1; then
    fail "threshold '$bad' is rejected"
  else
    pass "threshold '$bad' is rejected"
  fi
done
if bash scripts/pick-runner.sh --lane heavy --included-minutes . --runners $fx/runners-nuc-idle.json --usage $fx/usage-under.json >/dev/null 2>&1; then
  fail "included minutes '.' is rejected"
else
  pass "included minutes '.' is rejected"
fi

stub=$(mktemp -d)
stubbin=$(mktemp -d)
data=$(mktemp -d)
trap 'rm -rf "$errfile" "$stub" "$stubbin" "$data"' EXIT
cp $fx/stub-curl.sh "$stubbin/curl"
chmod +x "$stubbin/curl"

fetch() {
  rm -rf "${data:?}"/* "${stub:?}"/*
  : > "$stub/args.log"
  : > "$stub/urls.log"
  PATH="$stubbin:$PATH" STUB_DIR="$stub" TOKEN="${FETCH_TOKEN-secret-token}" \
    bash scripts/fetch-router-data.sh --org acme --out "$data" 2>"$errfile"
}

stub_set() { cp "$fx/$2" "$stub/$1.json"; }

fetch_ok() {
  stub_set runners-1 runners-page-1.json
  stub_set runners-n runners-page-2.json
  stub_set usage usage-under.json
}

run_stub() {
  rm -rf "${data:?}"/* "${stub:?}"/*
  : > "$stub/args.log"
  : > "$stub/urls.log"
  "$@"
  PATH="$stubbin:$PATH" STUB_DIR="$stub" TOKEN="secret-token" \
    bash scripts/fetch-router-data.sh --org acme --out "$data" 2>"$errfile"
}

run_stub fetch_ok
if [ "$(jq '.runners | length' "$data/runners.json")" = 2 ] && [ -f "$data/usage.json" ] && [ ! -e "$data/runners.error" ] && [ ! -e "$data/usage.error" ]; then
  pass "fetch merges two runner pages and saves usage"
else
  fail "fetch merges two runner pages and saves usage: $(ls "$data")"
fi
got=$(bash scripts/pick-runner.sh --lane heavy --data-dir "$data" 2>"$errfile")
if [ "$got" = "$NUC" ]; then pass "pick-runner reads the fetched data dir"; else fail "pick-runner reads the fetched data dir: got '$got'"; fi
if grep -q 'secret-token' "$stub/args.log"; then
  fail "token is not on curl's command line"
else
  pass "token is not on curl's command line"
fi
if grep -q 'secret-token' "$stub/stdin.log"; then pass "token is passed to curl on stdin"; else fail "token is passed to curl on stdin"; fi

FETCH_TOKEN="" fetch
if grep -q 'RUNNER_ROUTER_TOKEN' "$data/runners.error" && grep -q 'RUNNER_ROUTER_TOKEN' "$data/usage.error" && [ ! -s "$stub/urls.log" ]; then
  pass "empty token writes both errors and calls no API"
else
  fail "empty token writes both errors and calls no API"
fi
got=$(bash scripts/pick-runner.sh --lane light --data-dir "$data" 2>"$errfile")
if [ "$got" = "$LIGHT" ] && grep -q '^::warning::.*RUNNER_ROUTER_TOKEN' "$errfile"; then
  pass "missing token end to end falls back with a warning"
else
  fail "missing token end to end: got '$got', stderr '$(cat "$errfile")'"
fi

setup_runners_403() { fetch_ok; echo 403 > "$stub/runners-1.code"; }
run_stub setup_runners_403
if grep -q 'HTTP 403' "$data/runners.error" && [ ! -e "$data/runners.json" ] && [ -f "$data/usage.json" ]; then
  pass "runner list HTTP error writes runners.error and still fetches usage"
else
  fail "runner list HTTP error: $(ls "$data")"
fi
got=$(bash scripts/pick-runner.sh --lane heavy --data-dir "$data" 2>"$errfile")
if [ "$got" = "$NUC" ] && grep -q '^::warning::.*HTTP 403' "$errfile"; then
  pass "runner list HTTP error end to end falls back with a warning"
else
  fail "runner list HTTP error end to end: got '$got'"
fi

setup_usage_500() { fetch_ok; echo 500 > "$stub/usage.code"; }
run_stub setup_usage_500
if grep -q 'HTTP 500' "$data/usage.error" && [ ! -e "$data/usage.json" ] && [ -f "$data/runners.json" ]; then
  pass "billing HTTP error writes usage.error"
else
  fail "billing HTTP error: $(ls "$data")"
fi

setup_curl_fail() { fetch_ok; : > "$stub/curl-fail"; }
run_stub setup_curl_fail
if [ -f "$data/runners.error" ] && [ -f "$data/usage.error" ] && [ ! -e "$data/runners.json" ]; then
  pass "curl failure writes both errors"
else
  fail "curl failure: $(ls "$data")"
fi

setup_no_total() { fetch_ok; stub_set runners-1 runners-no-total.json; }
run_stub setup_no_total
if [ -f "$data/runners.error" ] && [ "$(wc -l < "$stub/urls.log")" -le 2 ]; then
  pass "a runner page without total_count is an error and stops paging"
else
  fail "no total_count: $(ls "$data"), $(wc -l < "$stub/urls.log") urls"
fi

setup_merge_blocked() { fetch_ok; mkdir "$data/merged.json"; }
run_stub setup_merge_blocked
if grep -q 'could not be merged' "$data/runners.error" && [ ! -e "$data/runners.json" ] && [ "$(grep -c 'actions/runners' "$stub/urls.log")" = 1 ]; then
  pass "a failed page merge writes an error and stops paging"
else
  fail "failed page merge: $(ls "$data"), $(grep -c 'actions/runners' "$stub/urls.log") requests"
fi

setup_endless() {
  fetch_ok
  sed 's/"total_count": 2/"total_count": 1000/' "$fx/runners-page-1.json" > "$stub/runners-1.json"
  rm -f "$stub/runners-n.json"
}
run_stub setup_endless
if [ "$(grep -c 'actions/runners' "$stub/urls.log")" = 10 ]; then
  pass "paging stops after 10 pages"
else
  fail "paging stops after 10 pages: $(grep -c 'actions/runners' "$stub/urls.log") requests"
fi
got=$(bash scripts/pick-runner.sh --lane heavy --data-dir "$data" 2>"$errfile")
if [ "$got" = "$NUC" ] && grep -q '^::warning::.*truncated' "$errfile"; then
  pass "an unfinished paged list falls back with a truncation warning"
else
  fail "unfinished paged list: got '$got'"
fi

no_jq_dir=$(mktemp -d)
rm -rf "${data:?}"/* "${stub:?}"/*
: > "$stub/urls.log"
PATH="$no_jq_dir" STUB_DIR="$stub" TOKEN="secret-token" /bin/bash scripts/fetch-router-data.sh --org acme --out "$data" 2>"$errfile"
if grep -q 'jq' "$data/runners.error" && grep -q 'jq' "$data/usage.error" && [ ! -s "$stub/urls.log" ]; then
  pass "fetch without jq writes both errors naming jq and calls no API"
else
  fail "fetch without jq: $(ls "$data")"
fi

for args in "--out $data" "--org acme --out /nonexistent" "--org" "--org acme --bogus x --out $data"; do
  read -r -a argv <<<"$args"
  if TOKEN=t bash scripts/fetch-router-data.sh "${argv[@]}" >/dev/null 2>&1; then
    fail "fetch rejects bad arguments: $args"
  else
    pass "fetch rejects bad arguments: $args"
  fi
done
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
if grep -qxF '          for f in pick-runner.sh fetch-router-data.sh; do' "$wf" \
  && grep -qF 'bash .pick-runner/scripts/pick-runner.sh' "$wf" \
  && grep -qF 'bash .pick-runner/scripts/fetch-router-data.sh' "$wf"; then
  pass "workflow fetches exactly the two scripts it runs"
else
  fail "workflow fetches exactly the two scripts it runs"
fi
if grep -qxF '          set -euo pipefail' "$wf"; then
  pass "pick step fails when pick-runner.sh rejects its inputs"
else
  fail "pick step fails when pick-runner.sh rejects its inputs"
fi
if grep -q -- '--self "${RUNNER_NAME}"' "$wf"; then
  pass "pick step passes the runner's own name"
else
  fail "pick step passes the runner's own name"
fi
if grep -q 'Bearer' "$wf"; then
  fail "workflow keeps the token off command lines"
else
  pass "workflow keeps the token off command lines"
fi
if grep -Eq '^[^#]*(source|\. )[^|]*scripts/' scripts/fetch-router-data.sh; then
  fail "fetch-router-data.sh references no sibling script"
else
  pass "fetch-router-data.sh references no sibling script"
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
