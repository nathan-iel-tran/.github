# Changelog

## Unreleased

- feat-1: fleet PR template, reusable `pr-template-check.yml` workflow, and `check-pr-body.sh` with tests.
- feat-2: PR template polish: folded `<details>` Proof, `**Risk:**`/`**Rollback:**` labels, one-line hints; checker ignores skeleton-only lines (empty details/summary tags, bare code fences, bare bold labels) so an unfilled skeleton still fails.
- chore-1: OpenSpec baseline: `pr-template`, `pr-body-check` and `pr-template-workflow` specs describing current behaviour, `openspec/config.yaml`, repo CLAUDE.md.
- feat-3: `pr-template` check also enforces PR hygiene: title `[TICKET-123|NO-TICKET] type(scope)?: description` (via `PR_TITLE` env, skipped when unset), no Claude footer, Claude co-author line or emoji in the body, `## Why` opens with an ID, and a Proof that is only a "tested locally" claim fails. Callers get it on their next pin bump.
