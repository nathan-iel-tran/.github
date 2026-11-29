# .github

Default community health files for every `nathan-iel-tran` repo that doesn't define its own.

- `PULL_REQUEST_TEMPLATE.md`: fleet PR template (What / Why / Proof / Risk + rollback / Checklist). GitHub pre-fills it on new PRs.
- `.github/workflows/pr-template-check.yml`: reusable workflow that fails a PR whose body is missing a section, leaves one empty, or breaks the hygiene rules below. Bot PRs are skipped.
- `scripts/check-pr-body.sh`: the checker. Tests: `bash tests/test-check-pr-body.sh`.
- `.github/workflows/comment-check.yml`: reusable workflow that fails a PR adding comments outside the allowlist. Dependabot and Renovate PRs and PRs labelled `comments-ok` are skipped; other bots and agent Apps are checked.
- `scripts/check-comments.sh`, `scripts/comment-scan.awk`: the checker. Tests: `bash tests/test-check-comments.sh`.
- `openspec/`: behaviour specs for the template, the checker and the workflow. Changes go in `openspec/changes/<id>/`; see `CLAUDE.md`.

## Enforce in a repo

Add `.github/workflows/pr-template.yml`:

```yaml
name: PR template
on:
  pull_request:
    types: [opened, edited, reopened, synchronize]
jobs:
  pr-template:
    uses: nathan-iel-tran/.github/.github/workflows/pr-template-check.yml@<sha>
    with:
      ref: <same sha>
```

Then make `pr-template / check` a required status check if the repo uses branch protection.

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

## What the check enforces

- Template: `What`, `Why`, `Proof` and `Risk + rollback` present and non-empty (skeleton lines and HTML comments don't count).
- Title (from the `PR_TITLE` env, skipped when unset): `[TICKET-123] type(scope)?: description` or `[NO-TICKET] type: description`. The title becomes the squash subject.
- Body: no Claude "Generated with" footer, no Claude co-author line, no emoji, also none in the title (footer lines only match at line start; fenced code and terminal glyphs like check marks, ❯ and ➜ are ignored).
- `## Why` opens with an ID: ticket, `NO-TICKET` or an OpenSpec change id.
- `## Proof` is more than "tested locally".

Editing the title or body re-runs the check because callers trigger on `edited`.

## Rollout

Callers pin the workflow and checker by SHA, so a merge here changes nothing until each fleet repo bumps its `uses:` and `with: ref:` pins to the new commit. Expect red checks on open PRs whose title or body breaks the rules above; fix the PR text, not the check.
