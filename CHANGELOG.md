# Changelog

## Unreleased

- feat-1: fleet PR template, reusable `pr-template-check.yml` workflow, and `check-pr-body.sh` with tests.
- feat-2: PR template polish: folded `<details>` Proof, `**Risk:**`/`**Rollback:**` labels, one-line hints; checker ignores skeleton-only lines (empty details/summary tags, bare code fences, bare bold labels) so an unfilled skeleton still fails.
- chore-1: OpenSpec baseline: `pr-template`, `pr-body-check` and `pr-template-workflow` specs describing current behaviour, `openspec/config.yaml`, repo CLAUDE.md.
- feat-3: `comment-check`: `check-comments.sh` fails PRs that add comments outside the allowlist (license, public API docs, linked constraints, ticketed TODOs, reasoned suppressions), reusable `comment-check.yml` workflow with `comments-ok` label skip, fixture tests, dogfooded in CI. Not rolled out to fleet repos yet.
