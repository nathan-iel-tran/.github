## Why
Issues for the unattended engineer team are written to a fixed shape: Goal, Acceptance, Context, Assumptions, Out of scope. Issues filed by hand have no template, so they arrive missing Acceptance or Context and the engineer has to park them as a question.

## What Changes
- Add `.github/ISSUE_TEMPLATE/team-task.md` with the five headings the chief card uses, in that order.
- Add `tests/test-issue-template.sh` and run it in CI.
- No checker behaviour changes.

## Impact
- Every `nathan-iel-tran` repo without its own `ISSUE_TEMPLATE` directory offers the template in its New issue menu; nothing to pin.
- No existing PR body or issue newly fails.

## Non-goals
- No `config.yml`, so blank issues stay allowed.
- No issue-body checker.
