## MODIFIED Requirements

### Requirement: Checklist items
The `Checklist` section SHALL contain two unchecked task items: `Tests added or updated` and `CHANGELOG entry; PLAN only if phase, next or blocked changed; follow-ups filed, not added to TODO`.

#### Scenario: Checklist is advisory
- **WHEN** a PR body has all four required sections filled and its Checklist is missing or has unticked items
- **THEN** the checker still passes, because `Checklist` is not a required section

#### Scenario: Parallel PRs do not share edit lines
- **WHEN** an author follows the checklist on a PR that leaves the project's phase, next and blocked lines unchanged
- **THEN** the PR leaves PLAN.md untouched and adds no lines to TODO.md
