## 1. Test first
- [x] 1.1 `tests/test-checker-fetch.sh`: fails on the current checkout-based workflows

## 2. Workflows
- [x] 2.1 `pr-template-check.yml`: fetch `check-pr-body.sh` instead of checking out
- [x] 2.2 `comment-check.yml`: fetch `check-comments.sh` and `comment-scan.awk` instead of the second checkout
- [x] 2.3 `ci.yml`: run the new test

## 3. Wrap-up
- [x] 3.1 README, `docs/checks.md`, `openspec/config.yaml`, CLAUDE.md, CHANGELOG chore-3
- [x] 3.2 `openspec validate --all --strict`, all three test scripts print all passed, actionlint
- [x] 3.3 Benchmark before and after in the PR Proof
