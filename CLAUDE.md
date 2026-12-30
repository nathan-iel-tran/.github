# .github (dotgithub)

Fleet PR template, the reusable `pr-template` and `comment-check` workflows, and their bash/awk checkers. Public repo; ~23 fleet repos pin the workflows by SHA. Diagrams: [docs/diagrams.md](docs/diagrams.md).

## Stack and commands

- bash (`#!/bin/bash`, `set -euo pipefail`) and awk only. GitHub Actions. No lint is configured and no dependencies may be added without asking.
- Test: `bash tests/test-check-pr-body.sh`, `bash tests/test-check-comments.sh`, `bash tests/test-checker-fetch.sh` and `bash tests/test-issue-template.sh` and `bash tests/test-changelog.sh` and `bash tests/test-pick-runner.sh` and `bash tests/test-diff-coverage.sh`; each must print `all passed`. CI runs them. `pick-runner.sh` also needs `jq`; `diff-coverage.sh` needs `jq` and the pinned `diff-cover` (`pip install diff-cover==<DIFF_COVER_VERSION in diff-coverage.yml>`).
- Specs: `openspec validate --all --strict`.
- Changelog: never edit `CHANGELOG.md` in a PR. Add `changelog.d/<type-N>.md` with one line and no ID; `./scripts/changelog.sh next <feat|fix|docs|chore>` gives the ID; a branch named `<id>-<slug>` reserves it.
- Template headings and checker pass/fail semantics are a fleet-wide contract. Add the failing test case first.
- This repo's workflows run on `ubuntu-latest` because it is public; fleet callers default to the self-hosted runner.

## Layout

- `PULL_REQUEST_TEMPLATE.md`: the template.
- `.github/workflows/`: `pr-template-check.yml` and `comment-check.yml` (both `workflow_call`, inputs `ref`, `runs_on`), `ci.yml` (tests, plus both checks on this repo's own PRs).
- `pick-runner.yml` (`workflow_call`, runner router, see `docs/runner-router.md`) with `scripts/pick-runner.sh` and `scripts/fetch-router-data.sh`; `.github/actionlint.yaml` declares the custom runner labels. Run `actionlint` after workflow edits.
- `diff-coverage.yml` (`workflow_call`, changed-line coverage check, warn by default, see `docs/diff-coverage.md`) with `scripts/diff-coverage.sh`.
- `scripts/`: `check-pr-body.sh`; `check-comments.sh` with `comment-scan.awk`; `changelog.sh` (fragment tool).
- `changelog.d/`: one fragment per PR, folded into `CHANGELOG.md` at release.
- `tests/`: one plain-bash test file per script.
- `docs/`: `diagrams.md` and `diagrams/` (light/dark SVG pairs and their HTML sources), `checks.md` (rules, overrides, known limits), `runner-router.md` (pick-runner usage, token, failure behaviour), `diff-coverage.md` (caller wiring, warn-to-enforce flip).
- `openspec/`: specs per capability (`pr-template`, `pr-body-check`, `pr-template-workflow`, `comment-check`, `comment-check-workflow`, `runner-router-workflow`, `diff-coverage-workflow`, `repo-docs`) and `config.yaml`.

## Deploy

There is none. A merge to main changes nothing for a fleet repo until it bumps its `uses:` and `with: ref:` pins to the new SHA. Expect red checks on open PRs whose title or body breaks the rules; fix the PR text, not the check.

## OpenSpec

- `openspec/specs/<capability>/spec.md` is the source of truth for what the code does today. Read the relevant spec before changing behaviour; if code and spec disagree, treat it as a bug in one of them and say which.
- Non-trivial changes start as `openspec/changes/<id>/` (proposal.md, delta specs, tasks.md, design.md when warranted) before code. Run `openspec validate <id> --strict` before writing code.
- Never hand-edit `openspec/specs/` outside a change.
- Run `openspec validate --all --strict` before opening a PR that touches `openspec/`.
- Project context and per-artifact rules live in `openspec/config.yaml`.

## Diagrams

Edit `docs/diagrams/<name>.html` and `<name>-dark.html`, export both with the diagram-design skill's `scripts/export_svg.py --system-fonts`, and check the render in light and dark. Profile: `.diagram-design`. Public repo: no private hostnames, addresses or internal repo names in diagrams or docs.
