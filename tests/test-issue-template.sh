#!/bin/bash
set -uo pipefail

cd "$(dirname "$0")/.." || exit 2
failures=0

pass() { echo "ok   - $1"; }
fail() { echo "FAIL - $1"; failures=$((failures + 1)); }

assert() {
  local name="$1"
  shift
  if "$@"; then pass "$name"; else fail "$name"; fi
}

template=".github/ISSUE_TEMPLATE/team-task.md"

has_frontmatter() {
  [ "$(sed -n '1p' "$template")" = "---" ] && grep -q '^name: ' "$template" && grep -q '^about: ' "$template"
}

headings() {
  grep '^## ' "$template" | tr '\n' '|'
}

assert "team-task template exists" test -f "$template"
assert "template has name and about front matter" has_frontmatter
assert "headings match the chief card, in order" \
  test "$(headings)" = "## Goal|## Acceptance|## Context|## Assumptions|## Out of scope|"
assert "Acceptance uses WHEN/THEN" grep -q 'WHEN .* THEN' "$template"

if [ "$failures" -ne 0 ]; then
  echo "$failures failed"
  exit 1
fi
echo "all passed"
