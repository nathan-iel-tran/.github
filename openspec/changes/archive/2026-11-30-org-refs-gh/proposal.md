## Why

The repo is moving from `nathanielgtran` to the `nathan-iel-tran` org. The reusable workflows check the checker out from `nathanielgtran/.github`, and docs and the template link point there.

## What Changes

- `pr-template-check.yml` and `comment-check.yml` check out `nathan-iel-tran/.github`; input descriptions, README examples, the checker's template link and the comment-check test fixtures follow.
- The `pr-template-workflow` spec names the new owner.

## Non-goals

- Callers' `uses:` pins are updated by their own PRs.
- Merge only after the repo is transferred.

## Capabilities

Modified: `pr-template-workflow` (owner string in two requirements).

## Impact

- Both reusable workflows, README, `scripts/check-pr-body.sh` (message URL), `tests/test-check-comments.sh`, `openspec/config.yaml`; CHANGELOG chore-2.
