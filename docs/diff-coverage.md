# Diff coverage

`diff-coverage.yml` is a reusable workflow that fails a PR when too few of its changed executable lines are covered by tests. It reads a coverage report the caller's test job already produced, diffs against the PR base and reports the uncovered lines. It runs [diff-cover](https://github.com/Bachmann1234/diff_cover) (pinned in the workflow's `DIFF_COVER_VERSION`) through `scripts/diff-coverage.sh`.

## Inputs

| Input | Default | Meaning |
| --- | --- | --- |
| `coverage-file` | required | Name of an artifact uploaded earlier in the same run. It must hold exactly one file, lcov or Cobertura XML. |
| `threshold` | `90` | Minimum percent of changed executable lines that tests cover. |
| `mode` | `warn` | `warn` annotates and passes. `enforce` fails the job under the threshold. |
| `exclude` | empty | Newline-separated globs of paths to leave out (generated code, platform-specific code). Matched by diff-cover against the repo-relative path, the absolute path and the file name, so `*.py` excludes every Python file at any depth. |
| `ref` | `main` | Ref of this repo to load the script from; pin the same SHA as `uses:`. |
| `runs_on` | NUC | JSON runner label(s). |

Only lines the coverage report marks executable count. Comments, blank lines, docs and files the report does not mention are not counted. A PR with no changed executable lines passes.

## Output

- `::warning` (or `::error` when enforce is failing) annotations on each uncovered range, with file and line.
- A table in the job summary: covered and uncovered counts per file and the uncovered line numbers.
- A bad `mode`, a bad `threshold`, a missing or empty coverage file, an artifact with zero or several files, a missing `diff-cover` or `jq`, or a failing `diff-cover` run exits 2 in both modes. A broken setup is never reported as a warning.
- The runner needs `python3` with `venv` (the job installs the pinned `diff-cover` into a temporary venv), `jq` and `curl`.

## Wiring a caller

The test job produces the report and uploads it; this job runs after it.

```yaml
jobs:
  test:
    runs-on: [self-hosted, nuc]
    steps:
      - uses: actions/checkout@<sha>
      - run: <generate the report, see below>
      - uses: actions/upload-artifact@<sha>
        with:
          name: coverage-report
          path: coverage/lcov.info

  diff-coverage:
    needs: test
    if: github.event_name == 'pull_request'
    uses: nathan-iel-tran/.github/.github/workflows/diff-coverage.yml@<sha>
    with:
      coverage-file: coverage-report
      ref: <sha>
      exclude: |
        **/generated/**
        **/*_windows.go
```

Report commands, by stack:

| Stack | Command | Report |
| --- | --- | --- |
| Rust | `cargo llvm-cov --lcov --output-path coverage/lcov.info` | lcov |
| JS or TS | `vitest run --coverage --coverage.reporter=lcov` or `c8 --reporter=lcov npm test` | lcov |
| Python | `coverage run -m pytest && coverage xml -o coverage/coverage.xml` | Cobertura |
| Go | `go test -coverprofile=c.out ./... && gocov convert c.out \| gocov-xml > coverage/coverage.xml` | Cobertura |

Paths in the report may be absolute or relative to the repo root; diff-cover matches them against the paths in the diff. For a monorepo with several reports, merge them into one file first.

## Warn first, then enforce

Callers start on `mode: warn` (the default). It never fails a PR, so false positives cost nothing. After a week, read the annotations on merged PRs, add `exclude` globs for code that cannot be covered, then set `mode: enforce` in that repo. Tune `threshold` per repo the same way.

## Tests

`bash tests/test-diff-coverage.sh` runs the script against fixture lcov, Cobertura and diff files in `tests/fixtures/diff-coverage/`, plus a temporary git repo for the `--base` path. It needs `diff-cover` and `jq` on the PATH (CI installs the pinned version).
