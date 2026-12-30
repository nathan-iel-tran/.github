#!/bin/bash
set -uo pipefail

cd "$(dirname "$0")/.." || exit 2
failures=0
fx=tests/fixtures/diff-coverage
out=$(mktemp)
summary=$(mktemp)
trap 'rm -f "$out" "$summary"' EXIT

pass() { echo "ok   - $1"; }
fail() { echo "FAIL - $1"; failures=$((failures + 1)); }

run() {
  : >"$summary"
  GITHUB_STEP_SUMMARY="$summary" bash scripts/diff-coverage.sh --diff-file $fx/change.diff "$@" >"$out" 2>&1
}

check() {
  local name="$1" want_rc="$2" pattern="$3" got_rc="$4"
  if [ "$got_rc" -eq "$want_rc" ] && grep -qE -- "$pattern" "$out"; then
    pass "$name"
  else
    fail "$name: rc $got_rc, want $want_rc, pattern '$pattern', output: $(cat "$out")"
  fi
}

check_absent() {
  local name="$1" pattern="$2"
  if grep -qE -- "$pattern" "$out"; then fail "$name: found '$pattern' in: $(cat "$out")"; else pass "$name"; fi
}

run --coverage $fx/lcov.info --exclude 'src/gen/**' --threshold 70 --mode enforce
check "lcov at 75% passes a 70% threshold under enforce" 0 '75% of 8 changed executable lines' $?
check_absent "a passing run annotates uncovered lines as warnings, not errors" '^::error'

run --coverage $fx/lcov.info --exclude 'src/gen/**' --threshold 90 --mode enforce
check "lcov at 75% fails a 90% threshold under enforce" 1 '^::error file=src/app.py,line=6,endLine=6::' $?
grep -q '^::error file=src/app.py,line=9,endLine=9::' "$out" && pass "each uncovered range gets its own annotation" || fail "line 9 annotation missing: $(cat "$out")"
grep -q '| src/app.py | 6 | 2 | 6, 9 |' "$summary" && pass "step summary table lists the uncovered lines" || fail "summary: $(cat "$summary")"

run --coverage $fx/lcov.info --exclude 'src/gen/**' --threshold 90 --mode warn
check "the same failure under warn exits 0" 0 '^::warning file=src/app.py,line=6,endLine=6::' $?
check_absent "warn mode emits no errors" '^::error'

run --coverage $fx/lcov.info --exclude 'src/gen/**' --threshold 90
check "mode defaults to warn" 0 'mode warn' $?

run --coverage $fx/cobertura.xml --exclude 'src/gen/**' --threshold 90 --mode enforce
check "cobertura at 75% fails a 90% threshold under enforce" 1 '^::error file=src/app.py,line=6,endLine=6::' $?

run --coverage $fx/cobertura.xml --exclude 'src/gen/**' --threshold 70 --mode enforce
check "cobertura at 75% passes a 70% threshold" 0 '75% of 8' $?

run --coverage $fx/lcov.info --threshold 90 --mode enforce
check "without an exclusion the generated file counts and fails" 1 '^::error file=src/gen/api.py,line=1,endLine=5::' $?

run --coverage $fx/lcov.info --exclude 'src/gen/**' --threshold 90 --mode enforce
check_absent "an excluded path is neither annotated nor counted" 'src/gen/api.py'

run --coverage $fx/lcov.info --exclude "$(printf 'docs/**\nsrc/gen/**\n')" --threshold 70 --mode enforce
check "exclude takes one glob per line" 0 '75% of 8' $?

run --coverage $fx/lcov.info --exclude 'src/**' --threshold 90 --mode enforce
check "no changed executable lines passes" 0 'No changed executable lines' $?

run --coverage $fx/lcov.info --mode strict
check "an unknown mode is a usage error" 2 "mode must be 'warn' or 'enforce'" $?

run --coverage $fx/lcov.info --threshold 101
check "a threshold over 100 is a usage error" 2 'threshold must be a number from 0 to 100' $?

run --coverage $fx/lcov.info --threshold ninety
check "a non-numeric threshold is a usage error" 2 'threshold must be a number from 0 to 100' $?

run --coverage $fx/missing.info
check "a missing coverage file fails even under warn" 2 'is missing or empty' $?

repo=$(mktemp -d)
trap 'rm -f "$out" "$summary"; rm -rf "$repo"' EXIT
git -C "$repo" init -q -b main
git -C "$repo" config user.email t@example.com
git -C "$repo" config user.name t
printf 'x = 1\n' >"$repo/base.py"
git -C "$repo" add base.py
git -C "$repo" commit -q -m base
git -C "$repo" switch -q -c feature
printf 'a = 1\nb = 2\nc = 3\nd = 4\n' >"$repo/new.py"
git -C "$repo" add new.py
git -C "$repo" commit -q -m change
printf 'SF:new.py\nDA:1,1\nDA:2,1\nDA:3,0\nDA:4,0\nend_of_record\n' >"$repo/lcov.info"
script="$PWD/scripts/diff-coverage.sh"
(cd "$repo" && bash "$script" --coverage lcov.info --base main --threshold 90 --mode enforce) >"$out" 2>&1
check "a git base ref diffs the branch and fails under enforce" 1 '^::error file=new.py,line=3,endLine=4::' $?
(cd "$repo" && bash "$script" --coverage lcov.info --base main --threshold 50 --mode enforce) >"$out" 2>&1
check "a git base ref passes at a 50% threshold" 0 '50% of 4' $?

nodc=$(mktemp -d)
ln -s "$(command -v jq)" "$nodc/jq"
PATH="$nodc" "$(command -v bash)" scripts/diff-coverage.sh --coverage $fx/lcov.info --diff-file $fx/change.diff >"$out" 2>&1
check "a missing diff-cover fails even under warn" 2 "'diff-cover' is not installed" $?
rm -rf "$nodc"

run --coverage $fx/lcov.info --exclude "$(printf 'src/gen/**\r\n')" --threshold 70 --mode enforce
check "exclude lines with CRLF endings still match" 0 '75% of 8' $?

bash scripts/diff-coverage.sh >"$out" 2>&1
check "no arguments prints usage" 2 '^usage:' $?

bash scripts/diff-coverage.sh --coverage $fx/lcov.info >"$out" 2>&1
check "neither --base nor --diff-file prints usage" 2 '^usage:' $?

bash scripts/diff-coverage.sh --coverage $fx/lcov.info --base main --diff-file $fx/change.diff >"$out" 2>&1
check "both --base and --diff-file prints usage" 2 '^usage:' $?

bash scripts/diff-coverage.sh --coverage $fx/lcov.info --diff-file $fx/change.diff --mode >"$out" 2>&1
check "a flag with no value prints usage" 2 '^usage:' $?

bash scripts/diff-coverage.sh --coverage $fx/lcov.info --diff-file $fx/change.diff --bogus x >"$out" 2>&1
check "an unknown flag prints usage" 2 '^usage:' $?

if [ "$failures" -eq 0 ]; then
  echo "all passed"
else
  echo "$failures failed"
  exit 1
fi
