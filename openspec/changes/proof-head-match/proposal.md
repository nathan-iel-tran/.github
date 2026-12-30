## Why
Stale Proof is the most repeated review finding in the fleet: 80+ stale-head Proof findings in 14 days, and 19 of 20 findings that only the CI review caught were a Proof stamped with an older head than the PR head. `bin/pr-proof` already stamps `head <sha>` in the summary and the pasted output; nothing compares it to the PR head. A reviewer finds it by hand each time.

## What Changes
- `check-pr-body.sh`: when the `PR_HEAD_SHA` environment variable is set, every pr-proof line in `## Proof` (`N ok, M FAIL[, exit E], head <sha>`, also as the `pr-proof: ` footer inside the details output) must carry a 7 to 40 char hex SHA that is a prefix of `PR_HEAD_SHA`. Several lines are fine only when they carry the same SHA, which is how pr-proof prints them (summary and footer). Different SHAs, a short or non-hex SHA and a `(dirty tree)` suffix fail.
- The head comes only from `PR_HEAD_SHA`, which `pr-template-check.yml` sets from `github.event.pull_request.head.sha` in a step `env:` block. Nothing in the body can change what the body is compared against. A set `PR_HEAD_SHA` that is not a full lowercase hex SHA fails, so a broken workflow cannot silently disable the check.
- A Proof with no pr-proof line (screenshot Proof for UI, prose) is not compared; no existing rule requires a pr-proof line, so this check does not either. When `PR_HEAD_SHA` is unset the check is skipped, like `PR_TITLE`.
- Fixtures: the recorded bodies of do-no-work #254, #256, #250 and #274; the first three fail at their current stale head and pass at the head they were stamped with (#254 still fails its own count check, which is unrelated to the head), #274 passes at its head and fails at a newer one.

## Impact
- `scripts/check-pr-body.sh`, `.github/workflows/pr-template-check.yml`, `tests/test-check-pr-body.sh`, `tests/fixtures/proof-head/`, `docs/checks.md`, `PULL_REQUEST_TEMPLATE.md` hint, CHANGELOG.md.
- Fleet repos get the check on their next pin bump. Callers must trigger on `synchronize` (the documented caller does) so a push re-runs it; a body not edited after a push then fails until pr-proof is rerun and the body updated.
- Known limit: a body that omits the pr-proof line, or words it differently, is not caught.
