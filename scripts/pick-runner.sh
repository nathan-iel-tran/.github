#!/bin/bash
set -uo pipefail

lane=""
arm64_ok="false"
trusted="true"
threshold_pct=92
included_minutes=2000
runners_file=""
runners_error=""
usage_file=""
usage_error=""

die() { echo "pick-runner: $1" >&2; exit 2; }

while [ $# -gt 0 ]; do
  [ $# -ge 2 ] || die "$1 needs a value"
  case "$1" in
    --lane) lane="$2" ;;
    --arm64-ok) arm64_ok="$2" ;;
    --trusted) trusted="$2" ;;
    --threshold-pct) threshold_pct="$2" ;;
    --included-minutes) included_minutes="$2" ;;
    --runners) runners_file="$2" ;;
    --runners-error) runners_error="$2" ;;
    --usage) usage_file="$2" ;;
    --usage-error) usage_error="$2" ;;
    *) die "unknown argument $1" ;;
  esac
  shift 2
done

case "$lane" in
  heavy) lane_label="nuc" ;;
  light) lane_label="nuc-light" ;;
  *) die "--lane must be heavy or light" ;;
esac
case "$arm64_ok" in true | false) ;; *) die "--arm64-ok must be true or false" ;; esac
case "$trusted" in true | false) ;; *) die "--trusted must be true or false" ;; esac
case "$threshold_pct" in '' | *[!0-9.]*) die "--threshold-pct must be a number" ;; esac
case "$included_minutes" in '' | *[!0-9.]*) die "--included-minutes must be a number" ;; esac

self_hosted() { printf '["self-hosted","%s"]\n' "$1"; }

fallback() {
  echo "::warning::runner-router: $1; using the self-hosted $lane_label runner" >&2
  self_hosted "$lane_label"
  exit 0
}

command -v jq >/dev/null 2>&1 || fallback "jq is not installed on the runner"

[ -z "$runners_error" ] || fallback "$runners_error"
[ -n "$runners_file" ] || fallback "no runner list was supplied"
jq -e '(.runners | type) == "array"' "$runners_file" >/dev/null 2>&1 \
  || fallback "runner list is missing or not valid runner JSON"

listed=$(jq '.runners | length' "$runners_file")
total=$(jq '.total_count // 0' "$runners_file")
[ "$listed" -ge "$total" ] || fallback "runner list is truncated: $listed of $total runners returned"

idle_with_label() {
  jq -e --arg label "$1" '
    [.runners[] | select(.status == "online" and .busy == false and any(.labels[]?; .name == $label))] | length > 0
  ' "$runners_file" >/dev/null
}

if idle_with_label "$lane_label"; then
  self_hosted "$lane_label"
  exit 0
fi

if [ "$arm64_ok" = "true" ] && [ "$trusted" = "false" ] && idle_with_label "oci-a1"; then
  self_hosted "oci-a1"
  exit 0
fi

[ -z "$usage_error" ] || fallback "$usage_error"
[ -n "$usage_file" ] || fallback "no billing usage was supplied"
used=$(jq -e '
  [.usageItems[] | select((.product | ascii_downcase) == "actions" and (.unitType | ascii_downcase) == "minutes") | .quantity] | add // 0
' "$usage_file" 2>/dev/null) || fallback "billing usage is missing or not valid usage-report JSON"

if awk -v used="$used" -v pct="$threshold_pct" -v included="$included_minutes" \
  'BEGIN { exit !(used * 100 < pct * included) }'; then
  echo '"ubuntu-latest"'
else
  self_hosted "ryzen"
fi
