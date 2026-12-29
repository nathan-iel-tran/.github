#!/bin/bash
set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CL="$REPO/scripts/changelog.sh"
fail=0
check() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fail=1; fi; }

TMP="$(mktemp -d)"
export TRASH_DIR="$TMP/trash"
W="$TMP/w"
mkdir "$W" && cd "$W"
git init -q . && git config user.email t@example.invalid && git config user.name t
mkdir changelog.d
echo readme > changelog.d/README.md
printf '# Changelog\n\n## Unreleased\n- feat-2: old two\n- fix-7: old fix\n' > CHANGELOG.md
git add -A && git commit -qm init

echo "-- next"
echo "frag" > changelog.d/feat-5.md
check "next feat skips changelog and fragments" '[ "$("$CL" next feat)" = feat-6 ]'
check "next fix skips changelog" '[ "$("$CL" next fix)" = fix-8 ]'
check "next chore starts at 1" '[ "$("$CL" next chore)" = chore-1 ]'
check "next rejects bad type" '! "$CL" next bogus 2>/dev/null'

echo "-- check"
check "check passes on good fragments" '"$CL" check >/dev/null'
echo "x" > changelog.d/oops.md
check "check flags bad name" '! out=$("$CL" check 2>&1) && echo "$out" | grep -q oops.md'
mv changelog.d/oops.md "$TMP/"
printf 'one\ntwo\n' > changelog.d/fix-9.md
check "check flags two-line fragment" '! out=$("$CL" check 2>&1) && echo "$out" | grep -q fix-9.md'
mv changelog.d/fix-9.md "$TMP/"

echo "-- compile"
echo "new fix" > changelog.d/fix-9.md
"$CL" compile >/dev/null
check "compile adds entries under Unreleased in the CHANGELOG format" 'grep -qx -- "- feat-5: frag" CHANGELOG.md && grep -qx -- "- fix-9: new fix" CHANGELOG.md'
check "compile consumes the fragments" '[ -z "$(ls changelog.d | grep -v README.md)" ]'
check "compile keeps existing entries" 'grep -qx -- "- feat-2: old two" CHANGELOG.md'

W2="$TMP/w2"
mkdir -p "$W2/changelog.d"
cd "$W2"
printf '# Changelog\n' > CHANGELOG.md
echo "first" > changelog.d/chore-1.md
"$CL" compile >/dev/null
check "compile creates Unreleased when absent" 'grep -qx "## Unreleased" CHANGELOG.md && grep -qx -- "- chore-1: first" CHANGELOG.md'

if [ "$fail" -eq 0 ]; then echo "all passed"; fi
exit "$fail"
