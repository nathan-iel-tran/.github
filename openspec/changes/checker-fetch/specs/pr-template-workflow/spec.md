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
- **THEN** the checker script is downloaded from `nathan-iel-tran/.github` at that SHA, not from `main`

### Requirement: Checks the PR body
The job SHALL download `scripts/check-pr-body.sh` from `nathan-iel-tran/.github` at `ref` into `.pr-template-check/scripts` with a shell step, not `actions/checkout`, passing `ref` through an environment variable and failing the step on any HTTP or network error without a fallback. It SHALL then pass the PR body to the script on stdin through an environment variable, and fail when the script exits non-zero. It SHALL time out after 2 minutes.

#### Scenario: Body satisfies the template
- **WHEN** a human opens a PR whose body has all four required sections filled
- **THEN** the job succeeds

#### Scenario: Body skips a section
- **WHEN** a human opens a PR whose body leaves `## Proof` empty
- **THEN** the job fails with the checker's `::error::` annotation

#### Scenario: Body is edited
- **WHEN** a caller triggers on `edited` and the author fixes the body
- **THEN** the job runs again against the new body

#### Scenario: Checker cannot be downloaded
- **WHEN** `ref` does not exist or the download fails
- **THEN** the fetch step fails and the body is not checked

### Requirement: Repo CI
`.github/workflows/ci.yml` SHALL, on pull requests (opened, edited, reopened, synchronize, labeled, unlabeled) and pushes to `main`, run `bash tests/test-check-pr-body.sh`, `bash tests/test-check-comments.sh` and `bash tests/test-checker-fetch.sh` on `ubuntu-latest`. On pull requests it SHALL also call the reusable workflow from the local path with `ref` set to the PR head SHA and `runs_on` set to `"ubuntu-latest"`, so this repo's own PRs are held to the template using the checker as changed in the PR.

#### Scenario: Checker change is tested
- **WHEN** a PR changes `scripts/check-pr-body.sh`
- **THEN** CI runs the test scripts and the template check, which downloads the PR's version of the script

#### Scenario: Script gains a helper file
- **WHEN** a PR makes a checked script reference a new sibling file without adding it to the workflow's fetch list
- **THEN** `tests/test-checker-fetch.sh` fails

#### Scenario: Public repo never uses the NUC
- **WHEN** CI runs for a PR from a fork
- **THEN** every job runs on GitHub-hosted `ubuntu-latest`
