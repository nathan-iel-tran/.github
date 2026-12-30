#!/bin/bash
set -euo pipefail

org=""
out=""

die() { echo "fetch-router-data: $1" >&2; exit 2; }

while [ $# -gt 0 ]; do
  [ $# -ge 2 ] || die "$1 needs a value"
  case "$1" in
    --org) org="$2" ;;
    --out) out="$2" ;;
    *) die "unknown argument $1" ;;
  esac
  shift 2
done
[ -n "$org" ] || die "--org is required"
[ -d "$out" ] || die "--out must be an existing directory"

api_base="${GITHUB_API_URL:-https://api.github.com}"
token="${TOKEN:-}"

fail_both() {
  printf '%s\n' "$1" > "$out/runners.error"
  printf '%s\n' "$1" > "$out/usage.error"
  exit 0
}

[ -n "$token" ] || fail_both "RUNNER_ROUTER_TOKEN is not available to this workflow (pass the secret or use secrets: inherit)"
command -v jq >/dev/null 2>&1 || fail_both "jq is not installed on the runner"

api() {
  printf 'header = "Authorization: Bearer %s"\n' "$token" | curl -sS --retry 2 -K - -o "$2" -w '%{http_code}' \
    -H "Accept: application/vnd.github+json" \
    -H "X-GitHub-Api-Version: 2022-11-28" \
    "$1"
}

fetch_runners() {
  local page=1 code listed total
  echo '{"total_count":0,"runners":[]}' > "$out/runners.json"
  while :; do
    code=$(api "${api_base}/orgs/${org}/actions/runners?per_page=100&page=${page}" "$out/page.json") || {
      rm -f "$out/runners.json"
      echo "runner list request failed: curl could not reach the API" > "$out/runners.error"
      return
    }
    if [ "$code" != "200" ]; then
      rm -f "$out/runners.json"
      echo "runner list request failed: HTTP ${code}" > "$out/runners.error"
      return
    fi
    if ! jq -e '(.total_count | type) == "number" and (.runners | type) == "array"' "$out/page.json" >/dev/null 2>&1; then
      rm -f "$out/runners.json"
      echo "runner list response was not valid runner JSON" > "$out/runners.error"
      return
    fi
    if ! jq -s '{total_count: .[1].total_count, runners: (.[0].runners + .[1].runners)}' "$out/runners.json" "$out/page.json" > "$out/merged.json" \
      || ! mv "$out/merged.json" "$out/runners.json"; then
      rm -f "$out/runners.json"
      echo "runner list pages could not be merged" > "$out/runners.error"
      return
    fi
    listed=$(jq '.runners | length' "$out/runners.json")
    total=$(jq '.total_count' "$out/runners.json")
    if [ "$listed" -ge "$total" ] || [ "$page" -ge 10 ]; then
      return
    fi
    page=$((page + 1))
  done
}

fetch_usage() {
  local code
  code=$(api "${api_base}/organizations/${org}/settings/billing/usage?year=$(date -u +%Y)&month=$(date -u +%-m)" "$out/usage.json") || {
    rm -f "$out/usage.json"
    echo "billing usage request failed: curl could not reach the API" > "$out/usage.error"
    return
  }
  if [ "$code" != "200" ]; then
    rm -f "$out/usage.json"
    echo "billing usage request failed: HTTP ${code}" > "$out/usage.error"
  fi
}

fetch_runners
fetch_usage
rm -f "$out/page.json"
