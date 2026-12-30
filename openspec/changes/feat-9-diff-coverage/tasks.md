## 1. Test first
- [x] 1.1 `tests/test-diff-coverage.sh` with lcov, Cobertura and diff fixtures; fails with no script

## 2. Script and workflow
- [x] 2.1 `scripts/diff-coverage.sh`
- [x] 2.2 `.github/workflows/diff-coverage.yml`
- [x] 2.3 `ci.yml`: install the pinned diff-cover and run the new test

## 3. Wrap-up
- [x] 3.1 `docs/diff-coverage.md`, README, `CLAUDE.md`, `changelog.d/feat-9.md`
- [x] 3.2 `openspec validate --all --strict`, all test scripts print all passed, actionlint
