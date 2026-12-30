## ADDED Requirements

### Requirement: Checks that changed lines are covered
`.github/workflows/diff-coverage.yml` SHALL be callable with `workflow_call` and take inputs `coverage-file` (required, the name of an artifact from the same run holding one lcov or Cobertura XML file), `threshold` (default 90), `mode` (`warn` or `enforce`, default `warn`), `exclude` (newline-separated globs), `ref` (default `main`) and `runs_on`. It SHALL diff against the PR base and compute the percent of changed executable lines that the report marks covered.

#### Scenario: At or over the threshold
- **WHEN** the covered percent is at or over `threshold`
- **THEN** the job passes and uncovered lines are annotated as warnings

#### Scenario: Under the threshold in enforce mode
- **WHEN** the covered percent is under `threshold` and `mode` is `enforce`
- **THEN** each uncovered range is annotated with `::error` and its file and line, and the job fails

#### Scenario: Under the threshold in warn mode
- **WHEN** the covered percent is under `threshold` and `mode` is `warn`
- **THEN** each uncovered range is annotated with `::warning` and the job passes

#### Scenario: Excluded path
- **WHEN** a changed file matches a glob in `exclude`
- **THEN** its lines are neither counted nor annotated

#### Scenario: No executable changes
- **WHEN** no changed line is executable in the report
- **THEN** the job passes

#### Scenario: Summary
- **WHEN** the job runs
- **THEN** `$GITHUB_STEP_SUMMARY` holds a table of covered and uncovered counts and the uncovered line numbers per file

### Requirement: A broken setup is never a warning
The script SHALL exit non-zero in both modes for an unknown `mode`, a `threshold` outside 0 to 100, a missing or empty coverage file, a coverage directory that does not hold exactly one file, a missing `diff-cover` or `jq`, or a failing `diff-cover` run. The percent SHALL be computed exactly, so a result equal to `threshold` passes.

#### Scenario: Missing report
- **WHEN** the coverage file is missing under `mode: warn`
- **THEN** the job fails with an `::error::` naming the file

### Requirement: Logic is tested
`tests/test-diff-coverage.sh` SHALL cover pass, fail under enforce, warn-only under warn, an excluded path, lcov and Cobertura input and the git base path, and `ci.yml` SHALL run it.

#### Scenario: Logic changes
- **WHEN** a PR changes `scripts/diff-coverage.sh`
- **THEN** CI runs `tests/test-diff-coverage.sh`
