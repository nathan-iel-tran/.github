## ADDED Requirements

### Requirement: Checks the PR title
The job SHALL pass the PR title to `scripts/check-pr-body.sh` as the `PR_TITLE` environment variable, set from `github.event.pull_request.title` in a step `env:` block and never interpolated into a `run:` script. Callers that trigger on `edited` SHALL have the check re-run when the title changes.

#### Scenario: Title is malformed
- **WHEN** a human opens a PR titled `[SEC] fix: tighten headers`
- **THEN** the job fails with the checker's title error

#### Scenario: Title is edited
- **WHEN** the author edits the title to `[NO-TICKET] fix: tighten headers`
- **THEN** the job runs again and succeeds
