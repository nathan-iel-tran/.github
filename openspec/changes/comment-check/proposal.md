## Why

Agents use inline comments to justify wrong code ("this is fine because the API sometimes returns null"). The owner's policy is no comments by default. Prose in CLAUDE.md does not hold; a deterministic CI check does.

## What Changes

- New `scripts/check-comments.sh <base-ref>`: diffs `<base-ref>...HEAD`, scans only added lines in source files (ts/tsx/js/jsx/mjs/cjs/mts/cts, py, go, sh/bash, workflow yml/yaml, css, sql, rs) and fails on any comment that is not allowed. The scanning is `scripts/comment-scan.awk`.
- Allowed: shebangs, license and generated-file headers, public API doc comments (JSDoc, Rust `///` and `//!`, Python docstrings, Go doc comments on exported declarations), comments carrying a link, TODO/FIXME with a ticket id, lint suppressions that give a reason, and tool directives (`//go:build`, sqlc/goose markers, `yaml-language-server`, version tags after pinned `uses:`).
- Not allowed: narration, banners, commented-out code, prose explaining our own code, TODO without a ticket, suppressions without a reason.
- New reusable workflow `.github/workflows/comment-check.yml` mirroring `pr-template-check.yml`. A PR label `comments-ok` skips the job; the check never applies it.
- Tests in `tests/test-check-comments.sh`; CI runs them and dogfoods the check on this repo's own PRs.

Fleet-visible behaviour: nothing changes until a repo adds a caller workflow pinned to a SHA that contains this change. Once added, any PR adding a non-allowed comment goes red until the comment is removed or `comments-ok` is applied by a human. Existing comments are never flagged, only added lines.

Pickup: a separate rollout PR per repo (or one scripted sweep) adds `.github/workflows/comment-check.yml` calling the reusable workflow. Not done here.

## Non-goals

- Rolling the caller out to fleet repos.
- Languages beyond the list above, non-workflow yaml, or a full parser for each language.
- Deciding whether a comment is true or useful; the check is deliberately permissive on anything with a link or a doc position.
- Auto-applying `comments-ok`.

## Impact

- Specs: new `comment-check`, `comment-check-workflow`.
- Code: `scripts/check-comments.sh`, `scripts/comment-scan.awk`, `tests/test-check-comments.sh`, `.github/workflows/comment-check.yml`, `.github/workflows/ci.yml`, `README.md`, `CHANGELOG.md`, `openspec/config.yaml`.
