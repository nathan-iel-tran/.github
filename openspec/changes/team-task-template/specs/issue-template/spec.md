## ADDED Requirements

### Requirement: Team task issue template
The repo SHALL provide `.github/ISSUE_TEMPLATE/team-task.md` with front matter carrying `name` and `about`, and exactly these level-2 headings in this order: `Goal`, `Acceptance`, `Context`, `Assumptions`, `Out of scope`. The Acceptance section SHALL tell the author to write `WHEN ... THEN ...` bullets.

#### Scenario: Author opens a new issue
- **WHEN** a user starts a new issue in a fleet repo that has no `ISSUE_TEMPLATE` directory of its own
- **THEN** GitHub offers `Team task` and pre-fills the five headings

#### Scenario: Heading drift
- **WHEN** a heading is renamed, removed or reordered in the template
- **THEN** `tests/test-issue-template.sh` fails
