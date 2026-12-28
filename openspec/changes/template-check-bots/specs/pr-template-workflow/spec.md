## MODIFIED Requirements

### Requirement: Bot PRs skipped
The job SHALL NOT run when the PR author is `dependabot[bot]`. Other bots and agent Apps SHALL be checked.

#### Scenario: Dependabot PR
- **WHEN** Dependabot opens a PR
- **THEN** the check job is skipped and does not fail the PR

#### Scenario: Other bot PR
- **WHEN** a bot other than Dependabot opens a PR whose body leaves `## Proof` empty
- **THEN** the job runs and fails with the checker's `::error::` annotation
