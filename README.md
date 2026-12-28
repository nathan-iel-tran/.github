# .github

Default community health files for every `nathan-iel-tran` repo that doesn't define its own, plus two reusable workflows that fleet repos call to check pull requests. Public repo.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/diagrams/fleet-architecture-dark.svg">
  <img alt="A pull request in a fleet repo triggers caller workflows that pin this repo's reusable workflows by commit SHA. The pr-template-check workflow pipes the PR body to check-pr-body.sh and the comment-check workflow runs check-comments.sh on the diff. The pull request template pre-fills new PR bodies." src="docs/diagrams/fleet-architecture.svg">
</picture>

More diagrams: [docs/diagrams.md](docs/diagrams.md). Rules and known limits: [docs/checks.md](docs/checks.md).

- `PULL_REQUEST_TEMPLATE.md`: fleet PR template (What / Why / Proof / Risk + rollback / Checklist). GitHub pre-fills it on new PRs.
- `.github/workflows/pr-template-check.yml` + `scripts/check-pr-body.sh`: fails a PR whose body is missing a section, leaves one empty, or breaks the hygiene rules. Only Dependabot PRs are skipped; other bots are checked. Tests: `bash tests/test-check-pr-body.sh`.
- `.github/workflows/comment-check.yml` + `scripts/check-comments.sh`, `scripts/comment-scan.awk`: fails a PR that adds comments outside the allowlist. Dependabot and Renovate PRs and PRs labelled `comments-ok` are skipped. Tests: `bash tests/test-check-comments.sh`.
- Both workflows download only the scripts they run (`curl` from `raw.githubusercontent.com` at `ref`) instead of checking out this repo. A script that starts using a new sibling file must add it to the workflow's fetch list; `bash tests/test-checker-fetch.sh` enforces that.
- `openspec/`: behaviour specs, one per capability. Changes go in `openspec/changes/<id>/`; see `CLAUDE.md`.

Callers pin the workflow and checker by SHA, so a merge here changes nothing until each fleet repo bumps its pins.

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

For the comment check, add `.github/workflows/comment-check.yml` (not rolled out to the fleet yet) with the same shape: `types: [opened, edited, reopened, synchronize, labeled, unlabeled]`, `uses: nathan-iel-tran/.github/.github/workflows/comment-check.yml@<sha>`, `with: ref: <same sha>`. The `labeled` and `unlabeled` types are required or the `comments-ok` label has no effect. A human adds that label; agents never do.
