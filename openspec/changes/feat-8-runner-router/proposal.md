## Why

feat-8. A job's `runs-on` is fixed when the workflow is written, so a busy NUC queues work while other capacity sits idle, and hosted minutes are spent with no regard for the monthly allowance. A first job that picks the runner lets callers route to an idle self-hosted runner, then hosted while the allowance lasts, then the desktop.

## What Changes

- New reusable workflow `.github/workflows/pick-runner.yml` (`workflow_call`) with inputs `lane`, `arm64_ok`, `trusted`, `threshold_pct`, `included_minutes`, `ref` and output `runner`, a JSON string for `runs-on: ${{ fromJSON(needs.pick.outputs.runner) }}`.
- New `scripts/pick-runner.sh`: takes the runner-list JSON and the billing JSON as files and prints the chosen runner JSON. Priority: idle org runner labelled `nuc` (heavy) or `nuc-light` (light), then `oci-a1` when `arm64_ok` is true and `trusted` is false, then `"ubuntu-latest"` while Actions minutes used this month are under `threshold_pct` of `included_minutes`, then `["self-hosted","ryzen"]`.
- The pick job runs on `["self-hosted","nuc-light"]`, reads the org runner list and the org billing usage report with the org secret `RUNNER_ROUTER_TOKEN`, and falls back to the lane's self-hosted label with a `::warning::` when the token is missing or an API call fails.
- `tests/test-pick-runner.sh` with fixture JSON, run by `ci.yml`.
- README usage and caller snippet, `docs/` note on `ryzen`, changelog fragment.

## Non-goals

- No change to any other repo; the pilot rollout is a later PR.
- Creating or requesting the token; the owner installs `RUNNER_ROUTER_TOKEN`.
- Registering `oci-a1` or a `ryzen` pool.
- No existing check, input or exit code changes.

## Capabilities

Added: `runner-router-workflow`.

## Impact

- Fleet-visible: a new reusable workflow only. Nothing changes for a caller until it adds a pick job and bumps its pin.
- Pickup: callers pin `uses:` and `with: ref:` to the merge commit.
- Adds `jq` as a runtime dependency of the pick job on the `nuc-light` runner; a missing `jq` degrades to the warning fallback.
- No existing PR body or diff newly fails.
- Files: `pick-runner.yml`, `scripts/pick-runner.sh`, `scripts/fetch-router-data.sh`, `tests/test-pick-runner.sh` and `tests/fixtures/pick-runner/`, `.github/actionlint.yaml`, `ci.yml`, README, `docs/runner-router.md`, `openspec/config.yaml`, `CLAUDE.md`, `changelog.d/feat-8.md`.
