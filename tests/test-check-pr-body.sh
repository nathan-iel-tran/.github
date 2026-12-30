#!/bin/bash
# Tests for scripts/check-pr-body.sh. Run: bash tests/test-check-pr-body.sh
set -uo pipefail

cd "$(dirname "$0")/.."
CHECK=scripts/check-pr-body.sh
failures=0

expect() {
  local name="$1" want="$2" body="$3"
  local got=0
  printf '%s' "$body" | bash "$CHECK" >/dev/null 2>&1 || got=$?
  [ "$got" -ne 0 ] && got=1
  if [ "$got" -eq "$want" ]; then
    echo "ok   - $name"
  else
    echo "FAIL - $name (want exit $want, got $got)"
    failures=$((failures + 1))
  fi
}

FILLED='## What
Add login page.

## Why
[ABC-1] users cannot sign in.

## Proof
![screenshot](https://example.com/a.png)

## Risk + rollback
Low. Revert the PR.

## Checklist
- [x] Tests added or updated'

expect "filled template passes" 0 "$FILLED"
expect "untouched template fails" 1 "$(cat PULL_REQUEST_TEMPLATE.md)"
expect "empty body fails" 1 ""
expect "missing Proof fails" 1 "$(printf '%s\n' "$FILLED" | sed '/^## Proof/,/^$/d')"
expect "Proof with only a comment fails" 1 \
  "$(printf '%s\n' "$FILLED" | sed 's|^!\[screenshot\].*|<!-- todo -->|')"
expect "multi-line comment in Proof fails" 1 \
  "$(printf '%s\n' "$FILLED" | sed 's|^!\[screenshot\].*|@@C@@|' | awk '/^@@C@@$/ { print "<!--"; print "later"; print "-->"; next } { print }')"
expect "heading case-insensitive passes" 0 \
  "$(printf '%s\n' "$FILLED" | sed 's/^## Proof/## proof/')"
expect "text after inline comment counts" 0 \
  "$(printf '%s\n' "$FILLED" | sed 's|^!\[screenshot\].*|<!-- hint --> pytest: 12 passed|')"

SKEL_PROOF='<details>
<summary>Full output</summary>

```

```

</details>'
SKEL_RISK='**Risk:**
**Rollback:**'
with_proof() { printf '%s\n' "$FILLED" | R="$1" awk '/^!\[screenshot\]/ { print ENVIRON["R"]; next } { print }'; }
with_risk() { printf '%s\n' "$FILLED" | R="$1" awk '/^Low\. Revert/ { print ENVIRON["R"]; next } { print }'; }
crlf() { while IFS= read -r l || [ -n "$l" ]; do printf '%s\r\n' "$l"; done; }

expect "skeleton-only Proof fails" 1 "$(with_proof "$SKEL_PROOF")"
expect "skeleton-only Risk + rollback fails" 1 "$(with_risk "$SKEL_RISK")"
expect "skeleton with comment hints only fails" 1 "$(with_proof "<!-- hint -->
$SKEL_PROOF")"
expect "CRLF skeleton-only Proof fails" 1 "$(with_proof "$SKEL_PROOF" | crlf)"
expect "filled details block passes" 0 "$(with_proof '2 ok, 0 FAIL

<details>
<summary>Full output</summary>

```
ok - a
ok - b
2 ok, 0 FAIL
```

</details>')"
expect "result written in the summary passes" 0 "$(with_proof '<details>
<summary>87 ok, 0 FAIL</summary>

```
```

</details>')"
expect "text after the summary tag passes" 0 "$(with_proof '<details>
<summary>Full output</summary> 12 passed
</details>')"
expect "tilde fence skeleton fails" 1 "$(with_proof '<details>
<summary>Full output</summary>
~~~
~~~
</details>')"
expect "details open skeleton fails" 1 "$(with_proof '<details open>
<summary>Full output</summary>
```
```
</details>')"
expect "summary line plus empty skeleton passes" 0 "$(with_proof "all suites green
$SKEL_PROOF")"
expect "labels with text pass" 0 "$(with_risk '**Risk:** low, docs only.
**Rollback:** revert the PR.')"
expect "one label with text passes" 0 "$(with_risk '**Risk:**
**Rollback:** revert the PR.')"
expect "plain text Proof (old style) passes" 0 "$(with_proof 'pytest: 12 passed')"
expect "plain text Risk (old style) passes" 0 "$(with_risk 'Low. Revert the PR.')"
expect "new-shape template filled passes" 0 "$(cat PULL_REQUEST_TEMPLATE.md | sed \
  -e 's|^<!-- One line: what changed. -->|Add login page.|' \
  -e 's|^<!-- Ticket.*-->|[ABC-1] users cannot sign in.|' \
  -e 's|^<!-- Required\. One line.*-->|all suites green|' \
  -e 's|^\*\*Risk:\*\*.*|**Risk:** low.|')"

MATCH_BLOCK='36 ok, 0 FAIL, exit 0, head bab89163a411

<details>
<summary>Full output</summary>

```
$ bash tests/pr_proof_test.sh
ok   a
pr-proof: 36 ok, 0 FAIL, exit 0, head bab89163a411
```

</details>'
expect "pr-proof block passes" 0 "$(with_proof "$MATCH_BLOCK")"
expect "pr-proof block with CRLF passes" 0 "$(with_proof "$MATCH_BLOCK" | crlf)"

PAST_89='77 suites pass, 0 FAIL (`./tests/run-all.sh` at head 1780bb3, after merging #95 and main).

<details>
<summary>Full output</summary>

```
name                               result seconds
apply_test.sh                      pass   40
team_proof_gate_test.sh            pass   75
team_status_test.sh                pass   5
test_isolation_test.sh             pass   215
verify_test.sh                     pass   49
worktree_guard_test.sh             pass   5
tighten-tier                       pass   1
```

</details>'
expect "do-no-work #89: 77 suites claimed, 77 not in the output, fails" 1 "$(with_proof "$PAST_89")"
got_msg=$(printf '%s' "$(with_proof "$PAST_89")" | bash "$CHECK" 2>&1 || true)
if printf '%s\n' "$got_msg" | grep -q "^::error::'## Proof' summary claims 77 but"; then
  echo "ok   - do-no-work #89: the error names the number"
else
  echo "FAIL - do-no-work #89: the error names the number"
  failures=$((failures + 1))
fi
expect "claim not in the output fails" 1 "$(with_proof '645 ok, 0 FAIL

<details>
<summary>Full output</summary>

```
ok - a
169 ok, 0 FAIL
```

</details>')"
expect "claimed number only inside a longer number fails" 1 "$(with_proof '17 ok

<details>
<summary>Full output</summary>

```
1700 ok
```

</details>')"
expect "claimed number inside a decimal fails" 1 "$(with_proof '5 passed

<details>
<summary>Full output</summary>

```
took 1.5 seconds
```

</details>')"
expect "second claim missing fails" 1 "$(with_proof '10 passed, 3 failed

<details>
<summary>Full output</summary>

```
10 passed
```

</details>')"
expect "zero counts need not appear" 0 "$(with_proof '10 passed, 0 failed

<details>
<summary>Full output</summary>

```
10 passed
```

</details>')"
expect "claims in several words are all checked" 1 "$(with_proof 'team_lib 1077 ok, team_status 104 ok

<details>
<summary>Full output</summary>

```
$ bash tests/team_lib_test.sh  1077 ok, 0 FAIL
```

</details>')"
expect "output in a second details block counts" 0 "$(with_proof '5 ok, 6 ok

<details>
<summary>one</summary>

```
5 ok
```

</details>

<details>
<summary>two</summary>

```
6 ok
```

</details>')"
expect "no details block skips the comparison" 0 "$(with_proof '645 ok, 0 FAIL')"
expect "numbers before a non-count word are not claims" 0 "$(with_proof '301 code / 364 test lines, head 1571ba7

<details>
<summary>Full output</summary>

```
x
```

</details>')"
expect "a hex head ending in digits is not a claim" 0 "$(with_proof 'head abc123 ok

<details>
<summary>Full output</summary>

```
x
```

</details>')"
expect "claim in the output but not the summary is ignored" 0 "$(with_proof 'all green

<details>
<summary>Full output</summary>

```
645 ok
```

</details>')"

expect_title() {
  local name="$1" want="$2" title="$3"
  local got=0
  printf '%s' "$FILLED" | PR_TITLE="$title" bash "$CHECK" >/dev/null 2>&1 || got=$?
  [ "$got" -ne 0 ] && got=1
  if [ "$got" -eq "$want" ]; then
    echo "ok   - $name"
  else
    echo "FAIL - $name (want exit $want, got $got)"
    failures=$((failures + 1))
  fi
}
expect_title "title: NO-TICKET passes" 0 "[NO-TICKET] feat: add title check"
expect_title "title: ticket with scope and bang passes" 0 "[ABC-12] fix(api)!: reject empty ids"
expect_title "title: alphanumeric ticket passes" 0 "[K9-3] chore: bump deps"
expect_title "title: bracketed type fails (ka-chink #216)" 1 "[refactor]: table-drive mockup.copy"
expect_title "title: ticket without number fails (spending #253)" 1 "[SPEND] fix: net worth graph not rendering"
expect_title "title: SEC without number fails (ori-bot #287)" 1 "[SEC] fix: tighten headers"
expect_title "title: no ticket fails" 1 "feat: add title check"
expect_title "title: uppercase type fails" 1 "[NO-TICKET] Feat: add title check"
expect_title "title: missing description fails" 1 "[NO-TICKET] feat:"
expect_title "title: empty fails" 1 ""
unset PR_TITLE
expect "title unset skips the check" 0 "$FILLED"

CLAUDE_FOOTER='Generated with [Claude Code](https://claude.com/claude-code)'
with_what() { printf '%s\n' "$FILLED" | R="$1" awk '/^Add login page\./ { print ENVIRON["R"]; next } { print }'; }
with_why() { printf '%s\n' "$FILLED" | R="$1" awk '/^\[ABC-1\]/ { print ENVIRON["R"]; next } { print }'; }
expect "Claude footer fails" 1 "$(printf '%s\n\n%s' "$FILLED" "$CLAUDE_FOOTER")"
expect "Claude footer with robot emoji prefix fails" 1 "$(printf '%s\n\n🤖 %s' "$FILLED" "$CLAUDE_FOOTER")"
expect "Claude co-author fails" 1 "$(printf '%s\n\nCo-Authored-By: Claude <noreply@anthropic.com>' "$FILLED")"
expect "co-author lowercase fails" 1 "$(printf '%s\n\nco-authored-by: Claude Opus <noreply@anthropic.com>' "$FILLED")"
expect "human co-author passes" 0 "$(printf '%s\n\nCo-Authored-By: Sam <sam@example.com>' "$FILLED")"
expect "Claude footer in a comment passes" 0 "$(printf '%s\n\n<!-- %s -->' "$FILLED" "$CLAUDE_FOOTER")"
expect "rocket emoji fails" 1 "$(with_what 'Ship it 🚀')"
expect "dingbat emoji fails" 1 "$(with_what 'Done ✅')"
expect "check mark in prose passes" 0 "$(with_what '✓ login page added')"
expect "emoji in code fence passes" 0 "$(with_proof '87 ok, 0 FAIL

```
🚀 run
```')"
expect "accented text passes" 0 "$(with_what 'Add café login page — fast')"

expect "Why with NO-TICKET passes" 0 "$(with_why 'NO-TICKET. Users cannot sign in.')"
expect "Why with bare ticket passes" 0 "$(with_why 'ABC-1: users cannot sign in.')"
expect "Why with bolded ticket passes" 0 "$(with_why '**ABC-1** users cannot sign in.')"
expect "Why with OpenSpec change id passes" 0 "$(with_why 'pr-hygiene-checks: PR hygiene is not enforced.')"
expect "Why with prose first fails" 1 "$(with_why 'Users cannot sign in.')"
expect "Why with ticket mid-line fails" 1 "$(with_why 'Users cannot sign in, see ABC-1.')"
expect "Why with ticket glued to a word fails" 1 "$(with_why 'ABC-1x users cannot sign in.')"
expect "Why ID checked on first content line only" 1 "$(printf '%s\n' "$FILLED" | sed 's|^\[ABC-1\] users cannot sign in\.|Users cannot sign in.\n- ABC-1|')"

expect "Proof Tested locally fails" 1 "$(with_proof 'Tested locally.')"
expect "Proof tested locally lowercase fails" 1 "$(with_proof 'tested locally')"
expect "Proof works on my machine fails" 1 "$(with_proof 'Works on my machine')"
expect "Proof claim inside skeleton fails" 1 "$(with_proof 'Tested locally
<details>
<summary>Full output</summary>
```
```
</details>')"
expect "Proof claim plus result passes" 0 "$(with_proof 'Tested locally: 87 ok, 0 FAIL')"
expect "Proof claim plus second line passes" 0 "$(with_proof 'Tested locally.
87 ok, 0 FAIL')"

expect "inline-code mention of the footer passes" 0 "$(with_what 'Fails a `Generated with [Claude Code](x)` footer and a "Co-Authored-By: Claude" line')"
expect "prose mention mid-line passes" 0 "$(with_what 'The check rejects Co-Authored-By: Claude lines')"
expect "footer not on the last line fails" 1 "$(printf '%s\n\n%s\n\n## Extra\nmore text' "$FILLED" "$CLAUDE_FOOTER")"
expect "indented footer fails" 1 "$(printf '%s\n\n  %s' "$FILLED" "$CLAUDE_FOOTER")"
expect "blockquoted co-author fails" 1 "$(printf '%s\n\n> Co-Authored-By: Claude <noreply@anthropic.com>' "$FILLED")"
expect "prompt glyph in prose passes" 0 "$(with_what '❯ 87 passed')"
expect "arrow glyph in prose passes" 0 "$(with_what '➜ repo git:(main) → ✕ ✖ ✗')"
expect "warning emoji fails" 1 "$(with_what 'Careful ⚠️')"
expect "sparkles emoji fails" 1 "$(with_what 'New ✨')"
expect "cross mark emoji fails" 1 "$(with_what 'Nope ❌')"
expect "unclosed fence does not hide a footer" 1 "$(printf '%s\n\n```\n%s' "$FILLED" "$CLAUDE_FOOTER")"
expect "unclosed fence does not hide emoji" 1 "$(with_what '```
Ship it 🚀')"
expect "shorter inner fence does not close" 0 "$(with_proof '87 ok, 0 FAIL

````
```
🚀 run
```
````')"
expect "tilde fence is not closed by backticks" 0 "$(with_proof '87 ok, 0 FAIL

~~~
```
🚀 run
~~~')"
expect "Why with list marker passes" 0 "$(with_why '- ABC-1: users cannot sign in.')"
expect "Why with blockquote passes" 0 "$(with_why '> NO-TICKET. users cannot sign in.')"
expect "Why with markdown link passes" 0 "$(with_why '[ABC-1](https://example.com/ABC-1) users cannot sign in.')"
expect "Why with indented bullet passes" 0 "$(with_why '  * pr-hygiene-checks: users cannot sign in.')"
expect "CRLF Why without ID fails" 1 "$(with_why 'Users cannot sign in.' | crlf)"
expect "CRLF Why with ID passes" 0 "$(with_why 'ABC-1' | crlf)"
expect "CRLF tested-locally Proof fails" 1 "$(with_proof 'Tested locally.' | crlf)"
expect "CRLF footer fails" 1 "$(printf '%s\n\n%s' "$FILLED" "$CLAUDE_FOOTER" | crlf)"
expect_title "title: emoji fails" 1 "[NO-TICKET] feat: add title check 🚀"

HEAD_A=4d33776eeebaaf761fbdcb6d7fcae42a861d3a4f
expect_head() {
  local name="$1" want="$2" head="$3" pattern="$4" body="$5"
  local out got=0
  out=$(printf '%s' "$body" | PR_HEAD_SHA="$head" bash "$CHECK" 2>&1) || got=$?
  [ "$got" -ne 0 ] && got=1
  if [ "$got" -ne "$want" ]; then
    echo "FAIL - $name (want exit $want, got $got)"
    failures=$((failures + 1))
  elif [ -n "$pattern" ] && ! printf '%s\n' "$out" | grep -Eq "$pattern"; then
    echo "FAIL - $name (output lacks $pattern)"
    failures=$((failures + 1))
  else
    echo "ok   - $name"
  fi
}
fixture() { cat "tests/fixtures/proof-head/pr-$1.md"; }
STALE='head [0-9a-f]+ is not the PR head'
expect_head "head: do-no-work 256 at its stale head fails" 1 7ec4578007a3fbe6aca83c62fb7302259e9004b3 "$STALE" "$(fixture 256)"
expect_head "head: do-no-work 250 at its stale head fails" 1 7e4a8229e08a29f49cfe8f37c0fd37491d8ffaa4 "$STALE" "$(fixture 250)"
expect_head "head: do-no-work 274 at a newer head fails" 1 0123456789abcdef0123456789abcdef01234567 "$STALE" "$(fixture 274)"
expect_head "head: do-no-work 254 at its stale head fails on head" 1 "$HEAD_A" "$STALE" "$(fixture 254)"
expect_head "head: do-no-work 254 at its stamped head fails on counts only" 1 39c2ba28debca00000000000000000000000abcd "summary claims 169" "$(fixture 254)"
out254=$(fixture 254 | PR_HEAD_SHA=39c2ba28debca00000000000000000000000abcd bash "$CHECK" 2>&1 || true)
if printf '%s\n' "$out254" | grep -q 'PR head'; then echo "FAIL - head: do-no-work 254 at its stamped head has no head error"; failures=$((failures + 1)); else echo "ok   - head: do-no-work 254 at its stamped head has no head error"; fi
expect_head "head: do-no-work 274 at its matching head passes" 0 ce171356bd74a00000000000000000000000abcd "" "$(fixture 274)"
expect_head "head: do-no-work 256 at its matching head passes" 0 7ef446699a45a00000000000000000000000abcd "" "$(fixture 256)"
expect_head "head: do-no-work 250 at its matching head passes" 0 a21da18640c4a00000000000000000000000abcd "" "$(fixture 250)"

SUMMARY_LINE='3 ok, 0 FAIL, exit 0, head ce171356bd74'
FULL=ce171356bd74a00000000000000000000000abcd
expect_head "head: screenshot Proof without a pr-proof line passes" 0 "$FULL" "" "$FILLED"
expect_head "head: prose mentioning head is not a pr-proof line" 0 "$FULL" "" "$(with_proof 'Moved the head of the table; pytest: 12 passed')"
expect_head "head: matching summary line passes" 0 "$FULL" "" "$(with_proof "$SUMMARY_LINE")"
expect_head "head: summary without exit passes" 0 "$FULL" "" "$(with_proof '3 ok, 0 FAIL, head ce171356bd74')"
expect_head "head: uppercase hex in body passes" 0 "$FULL" "" "$(with_proof '3 ok, 0 FAIL, head CE171356BD74')"
expect_head "head: full 40 char sha in body passes" 0 "$FULL" "" "$(with_proof "3 ok, 0 FAIL, head $FULL")"
expect_head "head: same head twice passes" 0 "$FULL" "" "$(with_proof "$SUMMARY_LINE
pr-proof: $SUMMARY_LINE")"
expect_head "head: stale summary line fails" 1 "$FULL" "$STALE" "$(with_proof '3 ok, 0 FAIL, exit 0, head a21da18640c4')"
expect_head "head: matching line next to a stale one fails" 1 "$FULL" 'more than one distinct head' "$(with_proof "$SUMMARY_LINE
3 ok, 0 FAIL, head a21da18640c4")"
expect_head "head: short sha fails" 1 "$FULL" 'not a 7 to 40 char' "$(with_proof '3 ok, 0 FAIL, head ce1713')"
expect_head "head: one char sha fails" 1 "$FULL" 'not a 7 to 40 char' "$(with_proof '3 ok, 0 FAIL, head c')"
expect_head "head: garbage sha fails" 1 "$FULL" 'not a 7 to 40 char' "$(with_proof '3 ok, 0 FAIL, head zzzzzzzzzzzz')"
expect_head "head: empty sha fails" 1 "$FULL" 'not a 7 to 40 char' "$(with_proof '3 ok, 0 FAIL, head ')"
expect_head "head: dirty tree fails" 1 "$FULL" 'not a 7 to 40 char' "$(with_proof '3 ok, 0 FAIL, head ce171356bd74 (dirty tree)')"
expect_head "head: sha longer than 40 fails" 1 "$FULL" 'not a 7 to 40 char' "$(with_proof "3 ok, 0 FAIL, head ${FULL}0")"
STALE_HEX=a21da18640c4
NBSP=$(printf '\302\240')
expect_head "head: doubled spaces stale fails" 1 "$FULL" "$STALE" "$(with_proof "3  ok,  0  FAIL,  head  $STALE_HEX")"
expect_head "head: head then newline then stale sha fails" 1 "$FULL" "$STALE" "$(with_proof "3 ok, 0 FAIL, head
$STALE_HEX")"
expect_head "head: head then newline then matching sha passes" 0 "$FULL" "" "$(with_proof "3 ok, 0 FAIL, head
ce171356bd74")"
expect_head "head: colon after head stale fails" 1 "$FULL" "$STALE" "$(with_proof "3 ok, 0 FAIL, head: $STALE_HEX")"
expect_head "head: OK and fail lowercase stale fails" 1 "$FULL" "$STALE" "$(with_proof "3 OK, 0 fail, head $STALE_HEX")"
expect_head "head: Head capitalised stale fails" 1 "$FULL" "$STALE" "$(with_proof "3 ok, 0 FAIL, Head $STALE_HEX")"
expect_head "head: nbsp before stale sha fails" 1 "$FULL" "$STALE" "$(with_proof "3 ok, 0 FAIL, head${NBSP}$STALE_HEX")"
expect_head "head: html nbsp before stale sha fails" 1 "$FULL" "$STALE" "$(with_proof "3 ok, 0 FAIL, head&nbsp;$STALE_HEX")"
expect_head "head: nbsp before matching sha passes" 0 "$FULL" "" "$(with_proof "3 ok, 0 FAIL, head${NBSP}ce171356bd74")"
expect_head "head: bold matching sha passes" 0 "$FULL" "" "$(with_proof '3 ok, 0 FAIL, head **ce171356bd74**')"
expect_head "head: backtick matching sha passes" 0 "$FULL" "" "$(with_proof '3 ok, 0 FAIL, head `ce171356bd74`')"
expect_head "head: trailing period passes" 0 "$FULL" "" "$(with_proof '3 ok, 0 FAIL, head ce171356bd74.')"
expect_head "head: trailing path in parens passes" 0 "$FULL" "" "$(with_proof '3 ok, 0 FAIL, head ce171356bd74 (tests/foo.sh)')"
expect_head "head: bold stale sha fails on head" 1 "$FULL" "$STALE" "$(with_proof "3 ok, 0 FAIL, head **$STALE_HEX**")"
expect_head "head: hex followed by letters fails" 1 "$FULL" 'not a 7 to 40 char' "$(with_proof '3 ok, 0 FAIL, head ce171356bd74xyz')"
expect_head "head: dirty tree after stale sha fails" 1 "$FULL" 'not a 7 to 40 char' "$(with_proof "3 ok, 0 FAIL, head $STALE_HEX (dirty tree)")"
expect_head "head: short and full sha of one commit pass" 0 "$FULL" "" "$(with_proof "3 ok, 0 FAIL, head ce171356bd74
pr-proof: 3 ok, 0 FAIL, head $FULL")"
expect_head "head: full then short sha of one commit pass" 0 "$FULL" "" "$(with_proof "3 ok, 0 FAIL, head $FULL
pr-proof: 3 ok, 0 FAIL, head ce17135")"
expect_head "head: headless prose after counts passes" 0 "$FULL" "" "$(with_proof 'Playwright: 12 ok, 0 fail, headless chromium')"
expect_head "head: headers prose after counts passes" 0 "$FULL" "" "$(with_proof '12 ok, 0 fail, headers verified')"
expect_head "head: head-to-head prose after counts passes" 0 "$FULL" "" "$(with_proof '5 ok, 0 fail, head-to-head run')"
DIRTY_LINE='3 ok, 0 FAIL, head ce171356bd74 (dirty tree)'
two_bad=$(with_proof "$DIRTY_LINE
pr-proof: $DIRTY_LINE" | PR_HEAD_SHA="$FULL" bash "$CHECK" 2>&1 || true)
two_bad_errors=$(printf '%s\n' "$two_bad" | grep -c 'error' || true)
if [ "$two_bad_errors" -eq 1 ]; then echo "ok   - head: several bad lines give one error"; else echo "FAIL - head: several bad lines give one error"; failures=$((failures + 1)); fi
NUMENT='&#160;'
expect_head "head: numeric entity before stale sha fails" 1 "$FULL" "$STALE" "$(with_proof "3 ok, 0 FAIL, head${NUMENT}$STALE_HEX")"
expect_head "head: colon newline stale sha fails" 1 "$FULL" "$STALE" "$(with_proof "3 ok, 0 FAIL, head:
$STALE_HEX")"
expect_head "head: CRLF matching passes" 0 "$FULL" "" "$(with_proof "$SUMMARY_LINE" | crlf)"
expect_head "head: CRLF stale fails" 1 "$FULL" "$STALE" "$(with_proof '3 ok, 0 FAIL, head a21da18640c4' | crlf)"
expect_head "head: line outside Proof is ignored" 0 "$FULL" "" "$FILLED

## Lessons
- 3 ok, 0 FAIL, head a21da18640c4"
expect_head "head: line in an HTML comment is ignored" 0 "$FULL" "" "$(with_proof '<!-- 3 ok, 0 FAIL, head a21da18640c4 --> pytest: 12 passed')"
expect_head "head: env sha that is not 40 hex fails" 1 ce171356bd74 'PR_HEAD_SHA' "$(with_proof "$SUMMARY_LINE")"
SHA256=ce171356bd74a00000000000000000000000abcd000000000000000000000000
expect_head "head: 64 char env sha passes" 0 "$SHA256" "" "$(with_proof "$SUMMARY_LINE")"
expect_head "head: uppercase env sha fails" 1 "CE171356BD74A00000000000000000000000ABCD" 'PR_HEAD_SHA' "$(with_proof "$SUMMARY_LINE")"
expect_head "head: empty env sha fails" 1 "" 'PR_HEAD_SHA' "$(with_proof "$SUMMARY_LINE")"
expect_head "head: env sha is the only source of truth" 1 "$FULL" "$STALE" "$(with_proof "3 ok, 0 FAIL, head a21da18640c4

PR_HEAD_SHA=a21da18640c4a00000000000000000000000abcd")"
got=0
printf '%s' "$(with_proof '3 ok, 0 FAIL, head a21da18640c4')" | bash "$CHECK" >/dev/null 2>&1 || got=$?
if [ "$got" -eq 0 ]; then echo "ok   - head: PR_HEAD_SHA unset skips the head check"; else echo "FAIL - head: PR_HEAD_SHA unset skips the head check"; failures=$((failures + 1)); fi

expect_grep() {
  local name="$1" file="$2" pattern="$3"
  if grep -Eq "$pattern" "$file"; then
    echo "ok   - $name"
  else
    echo "FAIL - $name ($file lacks $pattern)"
    failures=$((failures + 1))
  fi
}
expect_grep "workflow passes title through env" .github/workflows/pr-template-check.yml 'PR_TITLE: \$\{\{ github\.event\.pull_request\.title \}\}'
expect_grep "workflow passes the head sha through env" .github/workflows/pr-template-check.yml 'PR_HEAD_SHA: \$\{\{ github\.event\.pull_request\.head\.sha \}\}'
expect_grep "workflow never interpolates the title in run" .github/workflows/pr-template-check.yml 'run: printf .%s. "\$\{PR_BODY\}"'
expect_grep "repo CI re-runs the check on edited" .github/workflows/ci.yml 'types: \[[^]]*edited[^]]*\]'
expect_grep "README caller documents the edited trigger" README.md 'types: \[opened, edited, reopened, synchronize\]'

[ "$failures" -eq 0 ] && echo "all passed" || { echo "$failures failed"; exit 1; }
