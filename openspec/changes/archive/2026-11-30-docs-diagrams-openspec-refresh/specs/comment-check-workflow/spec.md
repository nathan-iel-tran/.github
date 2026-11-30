## MODIFIED Requirements

### Requirement: Checks the PR's added lines
The job SHALL check out the calling repo with full history and no persisted credentials, check out `nathan-iel-tran/.github` at `ref` into `.comment-check`, and run `.comment-check/scripts/check-comments.sh origin/<base branch>` from the calling repo's root.

#### Scenario: PR adds a narrating comment
- **WHEN** a human opens a PR that adds `// this is fine because X`
- **THEN** the job fails with an `::error` annotation on that line
