#!/bin/bash
set -euo pipefail

usage() {
  echo "usage: diff-coverage.sh --coverage <file> (--base <ref> | --diff-file <file>) [--threshold <pct>] [--mode warn|enforce] [--exclude <globs>]" >&2
  exit 2
}

coverage=""
base=""
diff_file=""
threshold=90
mode=warn
exclude=""
while [ $# -gt 0 ]; do
  [ $# -ge 2 ] || usage
  case "$1" in
    --coverage) coverage="$2" ;;
    --base) base="$2" ;;
    --diff-file) diff_file="$2" ;;
    --threshold) threshold="$2" ;;
    --mode) mode="$2" ;;
    --exclude) exclude="$2" ;;
    *) usage ;;
  esac
  shift 2
done

[ -n "$coverage" ] || usage
if [ -z "$base" ] && [ -z "$diff_file" ]; then usage; fi
if [ -n "$base" ] && [ -n "$diff_file" ]; then usage; fi

for tool in diff-cover jq; do
  if ! command -v "$tool" >/dev/null; then
    echo "::error::'${tool}' is not installed" >&2
    exit 2
  fi
done
if [ "$mode" != warn ] && [ "$mode" != enforce ]; then
  echo "::error::mode must be 'warn' or 'enforce', got '${mode}'" >&2
  exit 2
fi
if ! [[ "$threshold" =~ ^[0-9]+(\.[0-9]+)?$ ]] || ! jq -en --argjson t "$threshold" '$t <= 100' >/dev/null; then
  echo "::error::threshold must be a number from 0 to 100, got '${threshold}'" >&2
  exit 2
fi
if [ -d "$coverage" ]; then
  mapfile -t found < <(find "$coverage" -type f)
  if [ "${#found[@]}" -ne 1 ]; then
    echo "::error::coverage directory '${coverage}' must hold exactly one file, found ${#found[@]}" >&2
    exit 2
  fi
  coverage="${found[0]}"
fi
if [ ! -s "$coverage" ]; then
  echo "::error::coverage file '${coverage}' is missing or empty" >&2
  exit 2
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
report="${work}/report.json"

args=(--format "json:${report}" --quiet)
if [ -n "$diff_file" ]; then
  args+=(--diff-file "$diff_file")
else
  args+=(--compare-branch "$base" --ignore-staged --ignore-unstaged)
fi
excludes=()
while IFS= read -r glob; do
  glob="${glob%$'\r'}"
  [ -n "$glob" ] && excludes+=("$glob")
done <<<"$exclude"
if [ ${#excludes[@]} -gt 0 ]; then
  args+=(--exclude "${excludes[@]}")
fi

if ! diff-cover "$coverage" "${args[@]}"; then
  echo "::error::diff-cover failed; check the base ref, the diff file and the coverage report format" >&2
  exit 2
fi

total=$(jq '.total_num_lines' "$report")
missed=$(jq '.total_num_violations' "$report")
exact=100
if [ "$total" -eq 0 ]; then
  pct=100
  summary="No changed executable lines to cover."
else
  pct=$(jq -n --argjson t "$total" --argjson m "$missed" '((($t - $m) * 10000 / $t) | round) / 100')
  exact=$(jq -n --argjson t "$total" --argjson m "$missed" '($t - $m) * 100 / $t')
  summary="${pct}% of ${total} changed executable lines are covered (threshold ${threshold}%, mode ${mode})."
fi

below=false
if [ "$missed" -gt 0 ] && jq -en --argjson p "$exact" --argjson t "$threshold" '$p < $t' >/dev/null; then
  below=true
fi

level=warning
if [ "$below" = true ] && [ "$mode" = enforce ]; then
  level=error
fi

jq -r --arg level "$level" '
  .src_stats | to_entries[] | select(.value.violation_lines | length > 0) |
  .key as $f |
  (.value.violation_lines | sort
    | reduce .[] as $n ([]; if length > 0 and .[-1][1] == $n - 1 then .[-1][1] = $n else . + [[$n, $n]] end))
  | .[] | "::\($level) file=\($f | gsub("%"; "%25") | gsub(","; "%2C") | gsub(":"; "%3A")),line=\(.[0]),endLine=\(.[1])::changed lines \(.[0])-\(.[1]) are not covered by tests"
' "$report"

if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
  {
    echo "### Diff coverage"
    echo
    echo "$summary"
    echo
    echo "| File | Covered | Uncovered | Uncovered lines |"
    echo "| --- | --- | --- | --- |"
    jq -r '.src_stats | to_entries[] |
      "| \(.key | gsub("\\|"; "\\|")) | \(.value.covered_lines | length) | \(.value.violation_lines | length) | \(.value.violation_lines | sort | map(tostring) | join(", ")) |"' "$report"
  } >>"$GITHUB_STEP_SUMMARY"
fi

echo "$summary"

if [ "$below" = false ]; then
  exit 0
fi
echo "::${level}::diff coverage ${pct}% is below ${threshold}%"
if [ "$mode" = enforce ]; then
  exit 1
fi
exit 0
