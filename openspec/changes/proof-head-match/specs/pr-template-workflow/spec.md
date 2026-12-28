## ADDED Requirements

### Requirement: Passes the PR head SHA
The job SHALL pass the PR head SHA to `scripts/check-pr-body.sh` as the `PR_HEAD_SHA` environment variable, set from `github.event.pull_request.head.sha` in a step `env:` block and never interpolated into a `run:` script.

#### Scenario: Stale Proof after a push
- **WHEN** a PR body carries `head a21da18640c4` and the latest push moved the head to another SHA
- **THEN** the job fails with the checker's head error
