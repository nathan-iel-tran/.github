# .github

Default community health files for every `nathanielgtran` repo that doesn't define its own.

- `PULL_REQUEST_TEMPLATE.md`: fleet PR template (What / Why / Proof / Risk + rollback / Checklist). GitHub pre-fills it on new PRs.
- `.github/workflows/pr-template-check.yml`: reusable workflow that fails a PR whose body is missing a section, leaves one empty, or breaks the hygiene rules below. Bot PRs are skipped.
- `scripts/check-pr-body.sh`: the checker. Tests: `bash tests/test-check-pr-body.sh`.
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
    uses: nathanielgtran/.github/.github/workflows/pr-template-check.yml@<sha>
    with:
      ref: <same sha>
```

Then make `pr-template / check` a required status check if the repo uses branch protection.

## What the check enforces

- Template: `What`, `Why`, `Proof` and `Risk + rollback` present and non-empty (skeleton lines and HTML comments don't count).
- Title (from the `PR_TITLE` env, skipped when unset): `[TICKET-123] type(scope)?: description` or `[NO-TICKET] type: description`. The title becomes the squash subject.
- Body: no Claude "Generated with" footer, no Claude co-author line, no emoji, also none in the title (footer lines only match at line start; fenced code and terminal glyphs like check marks, ❯ and ➜ are ignored).
- `## Why` opens with an ID: ticket, `NO-TICKET` or an OpenSpec change id.
- `## Proof` is more than "tested locally".

Editing the title or body re-runs the check because callers trigger on `edited`.

## Rollout

Callers pin the workflow and checker by SHA, so a merge here changes nothing until each fleet repo bumps its `uses:` and `with: ref:` pins to the new commit. Expect red checks on open PRs whose title or body breaks the rules above; fix the PR text, not the check.
