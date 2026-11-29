## MODIFIED Requirements

### Requirement: Reusable workflow interface
The workflow SHALL be callable through `workflow_call` with two optional string inputs: `ref`, the `nathan-iel-tran/.github` ref the checker is loaded from, defaulting to `main`; and `runs_on`, a JSON runner label or list of labels, defaulting to `["self-hosted", "nuc"]`. It SHALL request only `contents: read`.

#### Scenario: Fleet caller with defaults
- **WHEN** a fleet repo calls the workflow without `runs_on`
- **THEN** the job runs on a runner labelled `self-hosted` and `nuc`

#### Scenario: Caller overrides the runner
- **WHEN** a caller passes `runs_on: '"ubuntu-latest"'`
- **THEN** the job runs on `ubuntu-latest`

#### Scenario: Caller pins the checker
- **WHEN** a caller passes `ref` as a commit SHA
- **THEN** the checker script is checked out from `nathan-iel-tran/.github` at that SHA, not from `main`

### Requirement: Checks the PR body
The job SHALL check out `nathan-iel-tran/.github` at `ref` into `.pr-template-check` without persisting credentials, pass the PR body to `scripts/check-pr-body.sh` on stdin through an environment variable, and fail when the script exits non-zero. It SHALL time out after 2 minutes.

#### Scenario: Body satisfies the template
- **WHEN** a human opens a PR whose body has all four required sections filled
- **THEN** the job succeeds

#### Scenario: Body skips a section
- **WHEN** a human opens a PR whose body leaves `## Proof` empty
- **THEN** the job fails with the checker's `::error::` annotation

#### Scenario: Body is edited
- **WHEN** a caller triggers on `edited` and the author fixes the body
- **THEN** the job runs again against the new body

