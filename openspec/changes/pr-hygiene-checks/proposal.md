## Why

NO-TICKET. About 25 fleet PRs landed in November with malformed squash subjects (`[refactor]: ...`, `[SPEND] fix: ...`, `[SEC] fix: ...`), and the PR title becomes the squash subject. Bodies also carry Claude footers, co-author lines and emoji, open `## Why` without an ID, or offer "tested locally" as Proof. Today only per-repo commit-msg hooks catch the commit side, and nothing catches the PR side. The fleet `pr-template` check already runs in about 15 repos, so it is the cheapest place to enforce this.

## What Changes

- `scripts/check-pr-body.sh` gains four checks, all reported through the existing `::error::` and failure-count flow:
  - Title: when the `PR_TITLE` environment variable is set, it must match `^\[(<ticket>|NO-TICKET)\] <type>(<scope>)?!?: <description>`, where `<ticket>` is `[A-Za-z][A-Za-z0-9]*-[0-9]+` and `<type>` is `[a-z]+`.
  - Attribution: the body (HTML comments and fenced code stripped) must not have a line starting `Generated with ... Claude Code` or `Co-Authored-By: ... Claude`, or contain an emoji (U+1F000-1FAFF, U+2600-26FF and the dingbat emoji; terminal glyphs such as check marks, ❯ and ➜ are allowed). The title gets the emoji check too.
  - Why ID: the first content line of `## Why` must start with an ID: a ticket, `NO-TICKET` or an OpenSpec change id (kebab-case), optionally wrapped in `[]`, backticks or bold.
  - Proof: a `## Proof` whose every content line is only a "tested locally"-style claim fails.
- `pr-template-check.yml` passes the PR title in through `env: PR_TITLE` (never interpolated into `run:`).
- README documents the new checks and the pin-bump rollout.

Fleet-visible behaviour: with the new checker, PRs with a non-conforming title, attribution text, a Why without an ID, or claim-only Proof newly fail. Without `PR_TITLE` set (an old caller workflow, or a local run) the title check is skipped. A title edit re-runs the check because callers already trigger on `edited`.

Pickup: callers pin the workflow and checker by SHA, so nothing changes until each pin is bumped. The sweep that bumps the ~15 pins is a separate rollout step, not part of this change.

## Non-goals

- Bumping fleet pins.
- Removing the per-repo `check-commit-msg.sh` copies.
- Validating that the ticket or OpenSpec id exists.
- Detecting other emoji ranges or other tool footers.

## Impact

- Specs: `pr-body-check`, `pr-template-workflow`.
- Code: `scripts/check-pr-body.sh`, `.github/workflows/pr-template-check.yml`, `tests/test-check-pr-body.sh`, `README.md`, `CHANGELOG.md`.
