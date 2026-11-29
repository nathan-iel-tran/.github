#!/bin/bash
set -uo pipefail

cd "$(dirname "$0")/.."
CHECK="$PWD/scripts/check-comments.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
failures=0

git_in() { git -C "$work/repo" -c user.name=t -c user.email=t@example.com "$@"; }

check_case() {
  local name="$1" want="$2" path="$3" base="${4:-}" body
  body=$(cat)
  rm -rf "$work/repo"
  mkdir -p "$work/repo"
  git_in init -q -b main
  mkdir -p "$work/repo/$(dirname "$path")"
  printf '%s\n' "$base" >"$work/repo/$path"
  git_in add -A
  git_in commit -q -m base
  git_in checkout -q -b feature
  printf '%s\n' "$body" >"$work/repo/$path"
  git_in add -A
  git_in commit -q -m change
  local out got=0
  out=$(cd "$work/repo" && bash "$CHECK" main 2>&1) || got=$?
  if [ "$got" -eq "$want" ]; then
    echo "ok   - $name"
  else
    echo "FAIL - $name (want exit $want, got $got)"
    printf '%s\n' "$out" | sed 's/^/       /'
    failures=$((failures + 1))
  fi
  LAST_OUT="$out"
}

pass() { check_case "$1" 0 "$2" "${3:-}"; }
fail() { check_case "$1" 1 "$2" "${3:-}"; }

fail_at() {
  local name="$1" line="$2" path="$3"
  check_case "$name" 1 "$path"
  if ! printf '%s\n' "$LAST_OUT" | grep -q "::error file=$path,line=$line::"; then
    echo "FAIL - $name (no annotation for $path:$line)"
    failures=$((failures + 1))
  fi
}

pass "no comments (ts)" src/a.ts <<'X'
export const total = (xs: number[]) => xs.reduce((a, b) => a + b, 0);
X

fail_at "justification comment fails (ts)" 3 src/a.ts <<'X'
export function f(x: { v: string | null }) {
  if (x.v === null) return '';
  // this is fine because the API sometimes returns null
  return x.v.trim();
}
X

fail "justification comment fails (ts, full text)" src/a.ts <<'X'
const v = res.data ?? [];
// this is fine because the API sometimes returns null
X

fail "trailing narration fails (ts)" src/a.ts <<'X'
const retries = 3; // retry a few times in case it flakes
X

fail "banner fails (ts)" src/a.ts <<'X'
// ==========
const a = 1;
X

fail "commented-out code fails (ts)" src/a.ts <<'X'
const a = 1;
// const b = compute(a);
X

fail "block comment narration fails (ts)" src/a.ts <<'X'
/*
 * We do this twice on purpose.
 */
run();
run();
X

fail "TODO without ticket fails (ts)" src/a.ts <<'X'
// TODO: handle errors
export const a = 1;
X

fail "JSX comment fails (tsx)" src/a.tsx <<'X'
export const A = () => <div>{/* wrapper */}x</div>;
X

pass "TODO with ticket passes (ts)" src/a.ts <<'X'
// TODO(ABC-123): handle errors
export const a = 1;
X

pass "FIXME with issue number passes (ts)" src/a.ts <<'X'
const a = 1; // FIXME #42
X

pass "jsdoc on export passes (ts)" src/a.ts <<'X'
/**
 * Sum the numbers.
 * @param xs values
 */
export function sum(xs: number[]): number {
  return xs.reduce((a, b) => a + b, 0);
}
X

pass "single-line jsdoc passes (ts)" src/a.ts <<'X'
/** Sum the numbers. */
export const sum = (xs: number[]) => xs.reduce((a, b) => a + b, 0);
X

fail "jsdoc attached to nothing fails (ts)" src/a.ts <<'X'
export const a = 1;

/** this explains the next bit */

export const b = 2;
X

pass "license header passes (ts)" src/a.ts <<'X'
/*
 * Copyright 2026 Example Pty Ltd
 * Licensed under the MIT License.
 */
export const a = 1;
X

pass "SPDX line passes (ts)" src/a.ts <<'X'
// SPDX-License-Identifier: MIT
export const a = 1;
X

pass "vendor constraint with link passes (ts)" src/a.ts <<'X'
// Stripe rejects empty metadata values: https://docs.stripe.com/api/metadata
const metadata = { note: 'x' };
X

pass "eslint-disable with reason passes (ts)" src/a.ts <<'X'
// eslint-disable-next-line no-console -- cli entrypoint prints to stdout
console.log('hi');
X

fail "eslint-disable without reason fails (ts)" src/a.ts <<'X'
// eslint-disable-next-line no-console
console.log('hi');
X

pass "block eslint-disable with reason passes (ts)" src/a.ts <<'X'
/* eslint-disable no-bitwise -- hash needs bit ops */
export const h = (x: number) => x | 0;
X

pass "ts-expect-error with reason passes (ts)" src/a.ts <<'X'
// @ts-expect-error upstream typings omit retry
client.retry(3);
X

fail "ts-expect-error without reason fails (ts)" src/a.ts <<'X'
// @ts-expect-error
client.retry(3);
X

pass "URL in a string is not a comment (ts)" src/a.ts <<'X'
const u = "http://example.com/#a";
const v = 'https://example.com//x';
const re = /https?:\/\//;
X

pass "URL in jsx text is not a comment (tsx)" src/a.tsx <<'X'
export const A = () => <a href="x">https://example.com</a>;
X

pass "template literal with comment markers is not a comment (ts)" src/a.ts <<'X'
const q = `
  // not a comment
  select 1 -- nor this
`;
X

pass "old comment untouched when other line changes (ts)" src/a.ts '// old narration
export const a = 1;' <<'X'
// old narration
export const a = 2;
X

pass "comment in markdown ignored" docs/a.md <<'X'
<!-- explains things -->
X

pass "comment in generated path ignored" node_modules/x/a.js <<'X'
// whatever
X

pass "no comments (py)" app/a.py <<'X'
def total(xs):
    return sum(xs)
X

fail_at "justification comment fails (py)" 3 app/a.py <<'X'
def f(x):
    if x is None:
        # this is fine because the API sometimes returns null
        return ""
    return x.strip()
X

fail "trailing narration fails (py)" app/a.py <<'X'
retries = 3  # retry a few times in case it flakes
X

fail "TODO without ticket fails (py)" app/a.py <<'X'
# TODO tidy this
x = 1
X

fail "bare string used as a comment fails (py)" app/a.py <<'X'
run()
run()
"""
we need both of these
"""
run()
X

pass "triple-quoted argument on its own line passes (py)" app/a.py <<'X'
cur.execute(
    """
    SELECT 1
    """
)
X

pass "added line starting with plus signs does not desync (sh)" scripts/a.sh <<'X'
#!/bin/bash
echo hi
++ foo
echo done
X

pass "docstring passes (py)" app/a.py <<'X'
"""Utilities for totals."""


def total(xs):
    """Sum the values."""
    return sum(xs)


class Box:
    """A box.

    Holds one value.
    """

    def get(self):
        return 1
X

pass "triple quotes in an expression pass (py)" app/a.py <<'X'
SQL = """
select 1  # not a comment
"""
print("""
# nor this
""")
X

pass "hash in a string passes (py)" app/a.py <<'X'
url = "http://example.com/#frag"
tag = '#hash'
X

pass "noqa with reason passes (py)" app/a.py <<'X'
import os  # noqa: F401 re-exported for plugins
X

fail "noqa without reason fails (py)" app/a.py <<'X'
import os  # noqa: F401
X

pass "type ignore with reason passes (py)" app/a.py <<'X'
x: int = "a"  # type: ignore[assignment] upstream stub is wrong
X

pass "shebang and coding line pass (py)" app/a.py <<'X'
#!/usr/bin/env python3
# -*- coding: utf-8 -*-
x = 1
X

pass "link comment passes (py)" app/a.py <<'X'
# PEP 3156 requires this: https://peps.python.org/pep-3156/
x = 1
X

pass "no comments (go)" pkg/a.go <<'X'
package pkg

func total(xs []int) int { return len(xs) }
X

fail_at "justification comment fails (go)" 5 pkg/a.go <<'X'
package pkg

func f(v *string) string {
	if v == nil {
		// this is fine because the API sometimes returns null
		return ""
	}
	return *v
}
X

fail "unexported function comment fails (go)" pkg/a.go <<'X'
package pkg

// helper does the thing we need here
func helper() {}
X

fail "trailing comment on a local fails (go)" pkg/a.go <<'X'
package pkg

func Run() {
	n := 3 // retry a few times
	_ = n
}
X

pass "comment above an exported struct field passes (go)" pkg/a.go <<'X'
package pkg

type Config struct {
	// Interval reuses the default unless overridden.
	Interval int
	Ticker   string // the APIR code
}
X

fail "section heading banner fails (go)" pkg/a.go <<'X'
package pkg

// --- Batch tests ---
func helper() {}
X

fail "prose starting with a keyword is flagged as plain comment (go)" pkg/a.go <<'X'
package pkg

func helper() {
	// for rows with a missing date we skip
	run()
}
X

pass "go doc comment on exported func passes (go)" pkg/a.go <<'X'
// Package pkg does things.
package pkg

// Run starts the worker and blocks until it stops.
func Run() {}

// Config holds settings.
type Config struct {
	// Name is the display name.
	Name string
}

// Load reads the config.
func (c *Config) Load() error { return nil }
X

pass "go doc comment in const block passes (go)" pkg/a.go <<'X'
package pkg

const (
	// ModeFast skips validation.
	ModeFast = iota
	// ModeSafe validates.
	ModeSafe
)
X

pass "go directives pass (go)" pkg/a.go <<'X'
//go:build linux

package pkg

//go:generate stringer -type=Mode
type Mode int
X

pass "nolint with reason passes (go)" pkg/a.go <<'X'
package pkg

var _ = exec.Command(name) //nolint:gosec // name is validated by the caller
X

fail "nolint without reason fails (go)" pkg/a.go <<'X'
package pkg

var _ = exec.Command(name) //nolint:gosec
X

pass "go raw string with comment markers passes (go)" pkg/a.go <<'X'
package pkg

var q = `
// not a comment
`
var u = "http://example.com"
X

pass "go rune quote passes (go)" pkg/a.go <<'X'
package pkg

var quote = '"'
var u = "http://example.com" + string(quote)
X

pass "no comments (sh)" scripts/a.sh <<'X'
#!/bin/bash
set -euo pipefail
echo hi
X

fail_at "justification comment fails (sh)" 3 scripts/a.sh <<'X'
#!/bin/bash
set -euo pipefail
# this is fine because the API sometimes returns null
curl -sf "$URL" || true
X

fail "trailing narration fails (sh)" scripts/a.sh <<'X'
#!/bin/bash
rm -f "$tmp" # clean up the temp file
X

fail "TODO without ticket fails (sh)" scripts/a.sh <<'X'
#!/bin/bash
# TODO make this faster
echo hi
X

fail "commented-out code fails (sh)" scripts/a.sh <<'X'
#!/bin/bash
# docker compose up -d;
echo hi
X

pass "shellcheck disable with reason passes (sh)" scripts/a.sh <<'X'
#!/bin/bash
# shellcheck disable=SC2086 word splitting is intended for flags
run $FLAGS
X

fail "shellcheck disable without reason fails (sh)" scripts/a.sh <<'X'
#!/bin/bash
# shellcheck disable=SC2086
run $FLAGS
X

pass "shellcheck source directive passes (sh)" scripts/a.sh <<'X'
#!/bin/bash
# shellcheck source=lib.sh
. ./lib.sh
X


pass "heredoc body passes (sh)" scripts/a.sh <<'X'
#!/bin/bash
cat <<'DOC'
# not a comment
// nor this
DOC
cat <<-TAB
	# tabbed body
	TAB
echo done
X

pass "hash in expansions and strings passes (sh)" scripts/a.sh <<'X'
#!/bin/bash
n=${#arr[@]}
echo "a # b" 'c # d' "$#"
awk '
  # inside an awk program
  { print }
' file
X

pass "string with hash after a quoted heredoc passes (sh)" scripts/a.sh <<'X'
#!/bin/bash
cat > "$f" <<'DOC'
body
DOC
printf '# comment\no/f  # trailing\n' > "$f"
X

fail "comment after heredoc end fails (sh)" scripts/a.sh <<'X'
#!/bin/bash
cat <<DOC
body
DOC
# narrate the next step
echo done
X

pass "license header passes (sh)" scripts/a.sh <<'X'
#!/bin/bash
# Copyright 2026 Example Pty Ltd. Licensed under the MIT License.
echo hi
X

pass "link comment passes (sh)" scripts/a.sh <<'X'
#!/bin/bash
# macOS sed needs the empty backup suffix: https://ss64.com/mac/sed.html
sed -i '' s/a/b/ f
X

fail "justification comment fails (workflow yml)" .github/workflows/a.yml <<'X'
name: ci
on: push
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      # this is fine because the cache is best effort
      - run: make test
X

pass "yml block scalar content is skipped (workflow yml)" .github/workflows/a.yml <<'X'
name: ci
on: push
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - run: |
          # shell comment inside a script
          make test
X

pass "pinned action version tag passes (workflow yml)" .github/workflows/a.yml <<'X'
name: ci
on: push
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@11bd71901bbe5b1630ceea73d27597364c9af683 # v4.2.2
X

pass "pinned action name and sha label passes (workflow yml)" .github/workflows/a.yml <<'Y'
name: ci
on: push
jobs:
  test:
    uses: nathan-iel-tran/do-no-work/.github/workflows/x.yml@11bd71901bbe5b1630ceea73d27597364c9af683 # do-no-work 11bd719
Y

pass "pinned action name and version label passes (workflow yml)" .github/workflows/a.yml <<'Y'
name: ci
on: push
jobs:
  test:
    uses: nathan-iel-tran/do-no-work/.github/workflows/x.yml@11bd71901bbe5b1630ceea73d27597364c9af683 # do-no-work v1.2.3
Y

fail_at "prose after a pinned action fails (workflow yml)" 6 .github/workflows/a.yml <<'Y'
name: ci
on: push
jobs:
  test:
    steps:
      - uses: actions/checkout@11bd71901bbe5b1630ceea73d27597364c9af683 # pinned so builds stay reproducible
Y

fail_at "label on an unpinned action fails (workflow yml)" 6 .github/workflows/a.yml <<'Y'
name: ci
on: push
jobs:
  test:
    steps:
      - uses: actions/checkout@v4 # do-no-work v1.2.3
Y

pass "public-safety marker passes (sh)" scripts/a.sh <<'Y'
#!/bin/bash
# public-safety: allow
echo hi
Y

fail_at "public-safety named in prose fails (sh)" 3 scripts/a.sh <<'Y'
#!/bin/bash
echo hi
# we skip this for public-safety reasons
Y

pass "regex after arrow containing a block opener (ts)" src/a.ts <<'Y'
const hosts = patterns.map(p => /^\*:\/\/\*\.([^/*]+)\/\*$/.exec(p));
const next = 1;
Y

fail_at "narration after a regex after arrow fails (ts)" 2 src/a.ts <<'Y'
const hosts = patterns.map(p => /^\*:\/\/\*\.([^/*]+)\/\*$/.exec(p));
// this is fine because patterns are validated upstream
Y

pass "yml outside workflows ignored" config/a.yml <<'X'
# anything goes
a: 1
X

pass "yaml-language-server and quoted hash pass (workflow yml)" .github/workflows/a.yml <<'X'
# yaml-language-server: $schema=https://json.schemastore.org/github-workflow.json
name: "ci # not a comment"
on: push
X

fail "narration fails (rs)" src/a.rs <<'X'
fn f() {
    // we have to clone here
    g(x.clone());
}
X

pass "rust doc comments and lifetimes pass (rs)" src/a.rs <<'X'
//! Crate docs.

/// Adds one.
pub fn add(x: &'static str) -> usize {
    let c = '/';
    x.len() + c as usize
}
X

fail "narration fails (css)" web/a.css <<'X'
/* make the header sticky */
header { position: sticky; }
X

pass "url in css passes (css)" web/a.css <<'X'
a { background: url("http://example.com/a.png"); }
X

fail "narration fails (sql)" db/a.sql <<'X'
-- remove duplicate rows first
delete from t where id in (select id from d);
X

pass "sqlc and goose markers pass (sql)" db/a.sql <<'X'
-- +goose Up
-- name: GetUser :one
select * from users where id = $1;
X

pass "triple-quoted sql argument with trailing comma passes (py)" app/a.py <<'X'
cur.execute(
    """
    select 1
    """,
    (x,),
)
X

pass "triple-quoted list items and dedent pass (py)" app/a.py <<'X'
ROWS = [
    """
    one
    """,
    """
    two
    """,
]
text = textwrap.dedent(
    """
    hello
    """
).strip()
X

pass "generated d.ts ignored (ts)" types/a.d.ts <<'X'
// whatever
export declare const a: number;
X

pass "generated header skips the file (ts)" src/a.ts <<'X'
// Code generated by tool. DO NOT EDIT.
// narration
export const a = 1;
X

pass "build directory ignored (ts)" build/a.js <<'X'
// whatever
X

fail_at "regex with a backtick does not open a template (ts)" 2 src/a.ts <<'X'
const a = s.replace(/`/g, "");
// this is fine because the input is trusted
const b = 1;
X

fail_at "regex with quote then comment is still seen (ts)" 3 src/a.ts <<'X'
const a = s.replace(/'/g, "");
const re = /[/"]+/.test(v);
// this is fine because v is trusted
X

pass "division is not a regex (ts)" src/a.ts <<'X'
const a = (x / 2) + y / 3;
const t = `${a}`;
X

fail_at "arithmetic shift is not a heredoc (sh)" 4 scripts/a.sh <<'X'
#!/bin/bash
(( x = 1 << SHIFT ))
echo hi
# narrate the next step
echo done
X

fail "jsdoc above a plain call fails (ts)" src/a.ts <<'X'
/** this is fine because the call is idempotent */
run();
X

pass "jsdoc above a method signature passes (ts)" src/a.ts <<'X'
class A {
  /** Runs it. */
  run(x: number): void {}
}
X

pass "jsdoc above an interface property passes (ts)" src/a.ts <<'X'
interface A {
  /** The name. */
  name?: string;
}
X

fail "rust doc comment above a call fails (rs)" src/a.rs <<'X'
fn f() {
    /// we have to clone
    g(x.clone());
}
X

fail_at "url passes only a short run (ts)" 6 src/a.ts <<'X'
// see https://example.com/spec
// first reason
// second reason
// third reason
// fourth reason
// fifth reason
const a = 1;
X

pass "url in a two line run passes (ts)" src/a.ts <<'X'
// The vendor requires this order
// https://example.com/spec section 4
const a = 1;
X

fail "license anchor needs the real wording (ts)" src/a.ts <<'X'
// this license check is fine
export const a = 1;
X

fail "indented call below a comment is not a go doc (go)" pkg/a.go <<'X'
package pkg

func Run() {
	// this is fine because send retries
	Send(x)
}
X

fail "ticket regex ignores UTF-8 (ts)" src/a.ts <<'X'
// TODO use UTF-8 here
export const a = 1;
X

fail "TODO as a word part is not special but TODO stays (ts)" src/a.ts <<'X'
const a = 1; // TODO later
X

fail "directive word inside prose fails (ts)" src/a.ts <<'X'
// we need prettier-ignore here because the table is aligned
const a = 1;
X

fail "noqa in prose fails (py)" app/a.py <<'X'
import os  # keep this, noqa: F401
X


full_scan_case() {
  local name="$1" want="$2" body="$3" out got=0
  rm -rf "$work/repo"; mkdir -p "$work/repo/src"
  git_in init -q -b main
  printf '%s\n' "$body" >"$work/repo/src/a.ts"
  git_in add -A; git_in commit -q -m only
  out=$(cd "$work/repo" && bash "$CHECK" 4b825dc642cb6eb9a060e54bf8d69288fbee4904 HEAD 2>&1) || got=$?
  if [ "$got" -eq "$want" ]; then echo "ok   - $name"; else echo "FAIL - $name (want exit $want, got $got)"; printf '%s\n' "$out" | sed 's/^/       /'; failures=$((failures + 1)); fi
}
full_scan_case "empty-tree base scans every line and fails on narration" 1 $'// loop over the items\nconst a = 1;'
full_scan_case "empty-tree base passes a clean file" 0 'const a = 1;'


ref_case() {
  local name="$1" want="$2" msg="$3" out got=0
  shift 3
  out=$(cd "$work/repo" && bash "$CHECK" "$@" 2>&1) || got=$?
  if [ "$got" -eq "$want" ] && printf '%s' "$out" | grep -q -- "$msg"; then echo "ok   - $name"; else echo "FAIL - $name (want exit $want with '$msg', got $got)"; printf '%s\n' "$out" | sed 's/^/       /'; failures=$((failures + 1)); fi
}
rm -rf "$work/repo"; mkdir -p "$work/repo/src"
git_in init -q -b main
printf 'const a = 1;\n' >"$work/repo/src/a.ts"; git_in add -A; git_in commit -q -m base
git_in checkout -q --orphan unrelated
printf '// narration\nconst b = 2;\n' >"$work/repo/src/a.ts"; git_in add -A; git_in commit -q -m other
ref_case "commit base with no merge base exits 2" 2 "no merge base" main HEAD
ref_case "missing base ref exits 2" 2 "base ref 'nope' not found" nope HEAD
ref_case "missing head ref exits 2" 2 "head ref 'nope' not found" main nope

[ "$failures" -eq 0 ] && echo "all passed" || { echo "$failures failed"; exit 1; }
