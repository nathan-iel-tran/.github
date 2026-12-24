# Changelog

## Unreleased
- feat-5: `pr-template` fails a Proof whose summary counts (`36 ok`, `77 suites pass`) do not appear in the output pasted inside its `<details>` block; zero counts and Proofs with no details block are not compared (OpenSpec proof-counts-in-output).
- docs-2: Checklist item now reads "CHANGELOG entry; PLAN only if phase, next or blocked changed; follow-ups filed, not added to TODO", so parallel PRs stop editing the same PLAN.md and TODO.md lines and stop re-merging main after every merge (OpenSpec checklist-shared-files).
- docs-1: diagram-design diagrams (fleet architecture, PR body check, comment check) in `docs/diagrams/`, `docs/diagrams.md`, `docs/checks.md` for the rules moved out of the README, a shorter README, refreshed CLAUDE.md and `openspec/config.yaml`. OpenSpec: the five finished changes are archived (adds `comment-check` and `comment-check-workflow` specs), stale spec text fixed, `repo-docs` spec added.
- chore-2: Reusable workflows, README, checker message and fixtures point at the `nathan-iel-tran` org (OpenSpec org-refs-gh). Merge after the repo transfer; callers update their `uses:` pins separately. The caller example comment at the top of `pr-template-check.yml` is gone; the README already documents the caller.

- feat-1: fleet PR template, reusable `pr-template-check.yml` workflow, and `check-pr-body.sh` with tests.
- feat-2: PR template polish: folded `<details>` Proof, `**Risk:**`/`**Rollback:**` labels, one-line hints; checker ignores skeleton-only lines (empty details/summary tags, bare code fences, bare bold labels) so an unfilled skeleton still fails.
- chore-1: OpenSpec baseline: `pr-template`, `pr-body-check` and `pr-template-workflow` specs describing current behaviour, `openspec/config.yaml`, repo CLAUDE.md.
- feat-3: `comment-check`: `check-comments.sh` fails PRs that add comments outside the allowlist (license, public API docs, linked constraints, ticketed TODOs, reasoned suppressions), reusable `comment-check.yml` workflow with `comments-ok` label skip, fixture tests, dogfooded in CI. Not rolled out to fleet repos yet.
- feat-4: `pr-template` check also enforces PR hygiene: title `[TICKET-123|NO-TICKET] type(scope)?: description` (via `PR_TITLE` env, skipped when unset), no Claude footer, Claude co-author line or emoji in the body, `## Why` opens with an ID, and a Proof that is only a "tested locally" claim fails. Callers get it on their next pin bump.
- fix-1: `check-comments.sh` accepts a tree (e.g. the empty tree `4b825dc6...`) as `<base>`, diffing two-dot (a commit base keeps `base...head`), so a whole-repo scan works.
- fix-2: `comment-scan.awk` no longer misreads a JS regex after `=>` containing `/*` as a block comment, allows `public-safety:` marker comments, and allows a short version or `<name> <version>` label after a SHA-pinned `uses:`.
