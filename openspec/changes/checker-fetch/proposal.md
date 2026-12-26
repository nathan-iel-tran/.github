## Why

chore-3. Both reusable workflows load their checker with `actions/checkout@v4` of `nathan-iel-tran/.github` into a sub-path. On a CPU-contended self-hosted runner a node-based checkout costs a median 3 s for the step, about 1 s for its post step and 1.3-3.6 s of action download in Set up job, to fetch two or three small files. The pr-template job's median is 16 s on the light lane against 4 s hosted; comment-check's is 21 s against 6 s.

## What Changes

- `pr-template-check.yml` and `comment-check.yml` replace the checker checkout with one shell step that downloads exactly the scripts they run, at `inputs.ref`, with `curl -fsSL --retry 2` from `raw.githubusercontent.com`, into the same directories as today (`.pr-template-check/scripts`, `.comment-check/scripts`). The run steps are unchanged.
- The ref reaches the step through an environment variable, never interpolated into the script body.
- comment-check keeps its first `actions/checkout` of the calling repo (`fetch-depth: 0`); the diff needs it.
- `tests/test-checker-fetch.sh` asserts each workflow fetches exactly the files its script needs, that every sibling file a script references through `dirname "$0"` is in the fetch list, and that no `actions/checkout` loads the checker. CI runs it.
- README and `docs/checks.md` describe the fetch.

## Non-goals

- No change to checker behaviour, inputs, exit codes or the PR body rules.
- No fallback to a checkout and no caching: a 404 or network error fails the step.
- Callers' pins are not bumped here.

## Capabilities

Modified: `pr-template-workflow` (Checks the PR body, Repo CI), `comment-check-workflow` (Checks the PR's added lines, Repo CI).

## Impact

- Fleet-visible: none in pass/fail semantics. The checker is the same repo at the same ref; the transport is raw file download instead of a git checkout, and needs no token because the repo is public.
- Pickup: each caller gets the saving when it bumps its `uses:` and `with: ref:` pins to the merge commit. Until then it keeps the checkout cost.
- No existing PR body or diff newly fails.
- Files: both reusable workflows, `ci.yml`, new test, README, `docs/checks.md`, `openspec/config.yaml`, `CLAUDE.md`, CHANGELOG chore-3.
