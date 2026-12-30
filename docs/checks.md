# Checks reference

Rules, overrides and known limits for the two fleet checks. Behaviour is specified in `openspec/specs/`; this page is the operator view. How the pieces connect: [diagrams.md](diagrams.md).

## What the check enforces

- Template: `What`, `Why`, `Proof` and `Risk + rollback` present and non-empty (skeleton lines and HTML comments don't count).
- Title (from the `PR_TITLE` env, skipped when unset): `[TICKET-123] type(scope)?: description` or `[NO-TICKET] type: description`. The title becomes the squash subject.
- Body: no Claude "Generated with" footer, no Claude co-author line, no emoji, also none in the title (footer lines only match at line start; fenced code and terminal glyphs like check marks, ❯ and ➜ are ignored).
- `## Why` opens with an ID: ticket, `NO-TICKET` or an OpenSpec change id.
- `## Proof` is more than "tested locally".
- When `## Proof` has a `<details>` block, each count in the summary above it (`36 ok`, `77 suites pass`; zero counts exempt) appears as a number in the pasted output. `pr-proof` in do-no-work prints both together. No details block, no comparison.
- Proof head (from the `PR_HEAD_SHA` env, which `pr-template-check.yml` sets from `github.event.pull_request.head.sha`; skipped when unset): every `pr-proof` line in `## Proof` (`50 ok, 0 FAIL, exit 0, head ce171356bd74`, the summary and the `pr-proof:` footer) must carry a 7 to 40 char hex SHA that is a prefix of the PR head. The same SHA repeated is normal; two different SHAs, a short or non-hex SHA and `(dirty tree)` fail. The head is never read from the body. A Proof with no `pr-proof` line (a screenshot, prose) is not compared, because no other rule requires one. Matching ignores case, repeated whitespace, no-break spaces, `head:` and a SHA on the line after `head`; text after the SHA is fine except `dirty`.

Known limits of the Proof head check:

- It compares only what the body says against the head at the time of the event. A body can still carry a correct head beside output from an older run, and a hand-typed `pr-proof` line with the right head passes.
- Only the `N ok, M FAIL, head <sha>` shape is read. A line in another shape (`head` before the counts, `fails`, a different separator, the SHA split over more than two lines) is not compared.
- A head with a trailing dirty marker other than the word `dirty` is accepted.
- A pr-proof line inside a fenced code block still counts, so quoting an old run there fails.

Editing the title or body re-runs the check because callers trigger on `edited`.

## Rollout

Both workflows load their checker with a plain `curl` of the needed script files from `raw.githubusercontent.com` at `ref` (no `actions/checkout`, no token; this repo is public). A bad ref or a network error fails the step. Files per workflow: `check-pr-body.sh`; `check-comments.sh` and `comment-scan.awk`.

Callers pin the workflow and checker by SHA, so a merge here changes nothing until each fleet repo bumps its `uses:` and `with: ref:` pins to the new commit. Expect red checks on open PRs whose title or body breaks the rules above; fix the PR text, not the check.

## comment-check

Policy: no comments by default. The check diffs `<base>...HEAD`, inspects only added lines, and fails each comment that is not allowed.

Allowed: shebangs; license and generated-file headers; public API doc comments (JSDoc, Rust `///` and `//!`, Python docstrings, Go comments directly above an exported declaration or field); a comment carrying an `http(s)` link (constraint forced by a vendor, platform or protocol); `TODO`/`FIXME` with a ticket id (`ABC-123` or `#123`); lint suppressions that give a reason (`eslint-disable ... -- why`, `@ts-expect-error why`, `# noqa: X why`, `//nolint:x // why`, `# shellcheck disable=SCxxxx why`); tool directives (`//go:build`, sqlc and goose markers, `yaml-language-server`, `public-safety:` markers); a trailing version or ref label (`v4.2.2`, `do-no-work v1.2.3`, a short SHA) after a `uses:` pinned to a 40-hex SHA.

Not allowed: narration, banners, commented-out code, prose explaining our own code, TODO without a ticket, suppressions without a reason.

Languages: ts/tsx/js/jsx/mjs/cjs/mts/cts, py, go, sh/bash, css, sql, rs, and yml/yaml under `.github/workflows/`. Generated or vendored paths are skipped.

Enforce in a repo, add `.github/workflows/comment-check.yml` (not rolled out to the fleet yet; that is a per-repo sweep after the pin is chosen):

```yaml
name: Comment check
on:
  pull_request:
    types: [opened, edited, reopened, synchronize, labeled, unlabeled]
jobs:
  comment-check:
    uses: nathan-iel-tran/.github/.github/workflows/comment-check.yml@<sha>
    with:
      ref: <same sha>
```

Override: a human adds the `comments-ok` PR label; the job is skipped. The check never applies the label, and agents must never add `comments-ok` themselves. Callers must list `labeled` and `unlabeled` in the trigger types or the label has no effect. Run locally with `bash scripts/check-comments.sh origin/main`; scan a whole repo with `bash scripts/check-comments.sh 4b825dc642cb6eb9a060e54bf8d69288fbee4904 HEAD` (the empty tree).

Known limits (heuristics, tuned to avoid false positives over misses):

- Line-based scanning, not a parser. Regex literals containing `//` or `/*`, JSX text containing `//` not preceded by `:`, and shell strings the scanner mis-tracks can be misread.
- Shell heredoc bodies, multi-line shell strings, YAML block scalars (`run: |`), Go raw strings and JS template literals are skipped, so a comment inside them is not seen.
- Doc comments are accepted by position only (above a declaration-looking line); wording is not checked. A link or a doc position lets a poor comment through.
- Only the line with a link, and its run when the run is 3 lines or fewer, gets the link pass.
- Python bare triple-quoted strings count as comments unless first in a module, directly after a `def`/`class` line, or after an assignment.
- Trailing comments on an exported Go struct field line are accepted as field docs.
- Only workflow yaml is scanned; other yaml and Markdown are ignored.
