# comment-check-workflow Specification

## Purpose
The reusable GitHub Actions workflow `.github/workflows/comment-check.yml` that fleet repos call to run the comment check against a PR's added lines, with its skip rules and the `comments-ok` human override.
## Requirements
### Requirement: Reusable workflow interface
`.github/workflows/comment-check.yml` SHALL be callable through `workflow_call` with the same two optional string inputs as the pr-template workflow: `ref` (checker ref, default `main`) and `runs_on` (JSON runner label(s), default `["self-hosted", "nuc"]`). It SHALL request only `contents: read` and time out after 5 minutes.

#### Scenario: Fleet caller with defaults
- **WHEN** a fleet repo calls the workflow without `runs_on`
- **THEN** the job runs on a runner labelled `self-hosted` and `nuc`

### Requirement: Checks the PR's added lines
The job SHALL check out the calling repo with full history and no persisted credentials, check out `nathan-iel-tran/.github` at `ref` into `.comment-check`, and run `.comment-check/scripts/check-comments.sh origin/<base branch>` from the calling repo's root.

#### Scenario: PR adds a narrating comment
- **WHEN** a human opens a PR that adds `// this is fine because X`
- **THEN** the job fails with an `::error` annotation on that line

### Requirement: Skips
The job SHALL NOT run when the PR author is `dependabot[bot]` or `renovate[bot]`, or when the PR carries the label `comments-ok`. Other bots and agent Apps SHALL be checked. Agents SHALL NOT apply `comments-ok`. The workflow SHALL NOT add or remove any label. Callers SHALL trigger on `labeled` and `unlabeled` so the label takes effect.

#### Scenario: Agent App PR
- **WHEN** a non-dependabot bot opens a PR adding a narrating comment
- **THEN** the job runs and fails

#### Scenario: Human override
- **WHEN** a human adds `comments-ok` to a failing PR
- **THEN** the job is skipped on the next run and does not fail the PR

### Requirement: Repo CI
`.github/workflows/ci.yml` SHALL run `bash tests/test-check-comments.sh` alongside the existing tests, and on pull requests SHALL call the reusable comment workflow from the local path with `ref` set to the PR head SHA and `runs_on` set to `"ubuntu-latest"`.

#### Scenario: Script change is tested
- **WHEN** a PR changes `scripts/check-comments.sh`
- **THEN** CI runs the comment tests and the comment check using the PR's version of the script

