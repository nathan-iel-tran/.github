## Why
Proof that does not match its pasted output is the most repeated correction in the fleet: 109 `important proof` claude-review findings on 36 do-no-work PRs in 30 days, 77 in the last 7. The count in the summary line differs from the output (about 60 of them), and a reviewer catches it by hand each time. The template check only asks that Proof is not empty and not a bare "tested locally". do-no-work feat-70 adds `bin/pr-proof`, which prints the summary line and the folded output together with a footer repeating the counts; this change makes the check fail the cases the tool prevents.

## What Changes
- `check-pr-body.sh`: when `## Proof` has a `<details>` block, every count in the text before the first `<details>` (a number followed by `ok`, `pass`, `passed`, `fail`, `failed` or their variants, with at most one word between, for example `77 suites pass`, `36 ok`) must appear as a whole number in the text inside the details blocks. Zero counts are exempt. A Proof with no details block is not compared.
- One error per body, naming the missing numbers.
- Checked against the 10 most recent merged do-no-work PRs: 3 fail (#155, #146 and #144, each a count that its pasted output does not show); the rest pass. Fixtures in the test: the real #89 Proof (`77 suites pass` over a table that never prints 77).

## Impact
- `scripts/check-pr-body.sh`, `tests/test-check-pr-body.sh`, `docs/checks.md`, `openspec/specs/pr-body-check/spec.md` (via this change), CHANGELOG.md.
- Fleet repos get the check on their next pin bump. Three existing test fixtures that claimed `87 ok, 0 FAIL` over an empty or unrelated output were changed to a summary with no count, since that is now the failing shape.
- Not in this change: checking that a stamped head SHA is an ancestor of the PR head.
