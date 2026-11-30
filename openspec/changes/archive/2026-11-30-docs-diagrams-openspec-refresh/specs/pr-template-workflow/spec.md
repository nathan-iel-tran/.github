## MODIFIED Requirements

### Requirement: Repo CI
`.github/workflows/ci.yml` SHALL, on pull requests (opened, edited, reopened, synchronize, labeled, unlabeled) and pushes to `main`, run `bash tests/test-check-pr-body.sh` and `bash tests/test-check-comments.sh` on `ubuntu-latest`. On pull requests it SHALL also call the reusable workflow from the local path with `ref` set to the PR head SHA and `runs_on` set to `"ubuntu-latest"`, so this repo's own PRs are held to the template using the checker as changed in the PR.

#### Scenario: Checker change is tested
- **WHEN** a PR changes `scripts/check-pr-body.sh`
- **THEN** CI runs both test scripts and the template check, which loads the PR's version of the script

#### Scenario: Public repo never uses the NUC
- **WHEN** CI runs for a PR from a fork
- **THEN** every job runs on GitHub-hosted `ubuntu-latest`
