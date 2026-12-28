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

fetch_list() {
  sed -n 's/^ *for f in \(.*\); do$/\1/p' "$1"
}

needed_files() {
  local entry="$1" seen=" $1 " queue="$1" cur f
  while [ -n "$queue" ]; do
    cur="${queue%% *}"
    if [ "$queue" = "$cur" ]; then queue=""; else queue="${queue#* }"; fi
    for f in scripts/*; do
      f="${f#scripts/}"
      case "$seen" in *" $f "*) continue ;; esac
      if grep -qF -- "$f" "scripts/$cur"; then
        seen="$seen$f "
        queue="${queue:+$queue }$f"
      fi
    done
  done
  printf "%s\n" ${seen} | sort | paste -sd' ' -
}

check_workflow() {
  local wf="$1" file entry dir want got
  file=".github/workflows/$wf"

  assert "$wf: no actions/checkout loads the checker repo" \
    bash -c '! grep -Eq "repository: *nathan-iel-tran/\.github|path: *\.(comment-check|pr-template-check)" "$1"' _ "$file"

  entry=$(sed -n 's|.*bash \(\.[a-z-]*\)/scripts/\([a-z-]*\.sh\).*|\1 \2|p' "$file" | head -n1)
  if [ -z "$entry" ]; then
    fail "$wf: run step invokes a checker script from a hidden directory"
    return
  fi
  dir="${entry% *}"
  entry="${entry#* }"

  want=$(needed_files "$entry")
  got=$(fetch_list "$file" | tr ' ' '\n' | sort | paste -sd' ' -)
  if [ "$got" = "$want" ]; then
    pass "$wf: fetch list is exactly the files $entry needs ($want)"
  else
    fail "$wf: fetch list '$got' differs from needed files '$want'"
  fi

  assert "$wf: fetches into $dir/scripts" grep -qF -- "$dir/scripts/\${f}" "$file"
  assert "$wf: curl fails on HTTP errors and retries" grep -Eq 'curl -fsSL --retry 2 ' "$file"
  assert "$wf: curl reads ref from the environment" grep -qF 'raw.githubusercontent.com/nathan-iel-tran/.github/${CHECKER_REF}/scripts/${f}' "$file"
  assert "$wf: CHECKER_REF is set from inputs.ref in env" grep -qF 'CHECKER_REF: ${{ inputs.ref }}' "$file"
  assert "$wf: no expression is interpolated into a curl line" bash -c '! grep "curl " "$1" | grep -qF "\${{"' _ "$file"
  assert "$wf: no curl fallback" bash -c '! grep -Eq "curl .*(\|\||;)" "$1"' _ "$file"
}

check_workflow pr-template-check.yml
check_workflow comment-check.yml

assert "comment-check.yml still checks out the calling repo with full history" \
  grep -qF 'fetch-depth: 0' .github/workflows/comment-check.yml

assert "pr-template-check.yml skips only dependabot" \
  grep -qxF "    if: github.event.pull_request.user.login != 'dependabot[bot]'" .github/workflows/pr-template-check.yml
assert "pr-template-check.yml does not skip every Bot user type" \
  bash -c '! grep -qF "user.type" "$1"' _ .github/workflows/pr-template-check.yml

assert "needed_files follows a sibling reference" \
  bash -c 'source /dev/stdin <<<"$(sed -n "/^needed_files()/,/^}/p" tests/test-checker-fetch.sh)"; [ "$(needed_files check-comments.sh)" = "check-comments.sh comment-scan.awk" ]'

[ "$failures" -eq 0 ] && echo "all passed" || { echo "$failures failed"; exit 1; }
