## 1. Test first
- [x] 1.1 `tests/test-pick-runner.sh` with fixtures for every scenario; fails with no script

## 2. Script and workflow
- [x] 2.1 `scripts/pick-runner.sh`
- [x] 2.2 `.github/workflows/pick-runner.yml`
- [x] 2.3 `ci.yml`: run the new test

## 3. Wrap-up
- [x] 3.1 README caller snippet, `docs/runner-router.md`, `openspec/config.yaml`, `CLAUDE.md`, `changelog.d/feat-8.md`
- [x] 3.2 `openspec validate --all --strict`, all test scripts print all passed, actionlint
