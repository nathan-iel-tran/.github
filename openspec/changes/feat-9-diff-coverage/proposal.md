## Why

feat-9. Test gaps on new error branches were the repeated review block on team-watch #89 (6 rounds) and .github #18 (5 rounds): each fix added untested branches and a reviewer found one at a time. A check that fails on uncovered changed lines catches them before review.

## What Changes

- New reusable workflow `.github/workflows/diff-coverage.yml` (`workflow_call`) with inputs `coverage-file` (artifact name), `threshold` (default 90), `mode` (`warn` default, or `enforce`), `exclude` (newline globs), `ref` and `runs_on`.
- New `scripts/diff-coverage.sh`: runs pinned `diff-cover` against the PR base on an lcov or Cobertura report, prints `::warning` or `::error` annotations per uncovered range, writes a table to `$GITHUB_STEP_SUMMARY` and exits 1 only under `enforce` below the threshold.
- `tests/test-diff-coverage.sh` with fixture lcov, Cobertura and diff files, run by `ci.yml`.
- `docs/diff-coverage.md` (caller wiring per stack, warn-to-enforce flip), README and CLAUDE.md lines, changelog fragment.

## Non-goals

- No change to any other repo; rollout is a later PR per repo.
- Producing the coverage report: the caller's test job does that.
- Branch coverage.

## Capabilities

Added: `diff-coverage-workflow`.

## Impact

- Fleet-visible: a new reusable workflow only. Nothing changes for a caller until it adds the job and bumps its pin. Default `warn` never fails a PR.
- Adds `diff-cover` (PyPI, pinned in the workflow and read by `ci.yml`) and `jq` as runtime dependencies of the job.
- Files: `diff-coverage.yml`, `scripts/diff-coverage.sh`, `tests/test-diff-coverage.sh` and `tests/fixtures/diff-coverage/`, `ci.yml`, `docs/diff-coverage.md`, README, `CLAUDE.md`, `changelog.d/feat-9.md`.
