## Why

chore-5. `pr-template-check.yml` skips every PR whose author type is `Bot`, so PRs opened by GitHub App bots and the team engine are never held to the template. Only Dependabot has a reason to skip: its PR bodies are generated and cannot follow the template.

## What Changes

- The job's `if:` becomes `github.event.pull_request.user.login != 'dependabot[bot]'`.
- `tests/test-checker-fetch.sh` asserts the condition and that `user.type` is no longer used.
- README line about bot PRs and the fleet-architecture diagram label (both HTML sources and both SVGs) updated.

## Non-goals

- No change to the checker script or the comment-check skip list.
- Callers' pins are not bumped here.

## Capabilities

Modified: `pr-template-workflow` (Bot PRs skipped).

## Impact

- Fleet-visible after a caller bumps its pins: PRs from App bots and agent Apps now fail the check until their body follows the template. Dependabot is unchanged.
- Files: `pr-template-check.yml`, `tests/test-checker-fetch.sh`, README, `docs/diagrams/fleet-architecture*`, CHANGELOG chore-5.
