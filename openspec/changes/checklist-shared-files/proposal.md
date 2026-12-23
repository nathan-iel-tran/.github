## Why
The checklist line `CHANGELOG / TODO / PLAN updated` sends every PR to edit the same lines of PLAN.md and TODO.md. When several PRs run in parallel, each merge leaves the others conflicting. They then need a merge commit, a fresh CI run and another review, about 10 minutes per PR per merge. This happened on 23 Dec 2026, when five do-no-work PRs re-merged main 2-4 times each, every time over the same PLAN.md Phase line.

## What Changes
- Replace the checklist item with `CHANGELOG entry; PLAN only if phase, next or blocked changed; follow-ups filed, not added to TODO`.
- The Checklist section stays advisory. No checker behaviour changes.

## Impact
- `PULL_REQUEST_TEMPLATE.md`, `openspec/specs/pr-template/spec.md` (via this change), CHANGELOG.md.
- Fleet repos pick up the new template text on their next PR. There is nothing to pin.
