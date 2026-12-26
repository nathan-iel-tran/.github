## MODIFIED Requirements

### Requirement: Checks the PR's added lines
The job SHALL check out the calling repo with full history and no persisted credentials, download `scripts/check-comments.sh` and `scripts/comment-scan.awk` from `nathan-iel-tran/.github` at `ref` into `.comment-check/scripts` with a shell step, not `actions/checkout`, passing `ref` through an environment variable and failing the step on any HTTP or network error without a fallback, and run `.comment-check/scripts/check-comments.sh origin/<base branch>` from the calling repo's root.

#### Scenario: PR adds a narrating comment
- **WHEN** a human opens a PR that adds `// this is fine because X`
- **THEN** the job fails with an `::error` annotation on that line

#### Scenario: Checker cannot be downloaded
- **WHEN** `ref` does not exist or a download fails
- **THEN** the fetch step fails and no lines are checked

### Requirement: Repo CI
`.github/workflows/ci.yml` SHALL run `bash tests/test-check-comments.sh` and `bash tests/test-checker-fetch.sh` alongside the existing tests, and on pull requests SHALL call the reusable comment workflow from the local path with `ref` set to the PR head SHA and `runs_on` set to `"ubuntu-latest"`.

#### Scenario: Script change is tested
- **WHEN** a PR changes `scripts/check-comments.sh`
- **THEN** CI runs the comment tests and the comment check using the PR's version of the script

#### Scenario: Scanner moves or gains a sibling
- **WHEN** `check-comments.sh` references a file next to it that the workflow does not download
- **THEN** `tests/test-checker-fetch.sh` fails
