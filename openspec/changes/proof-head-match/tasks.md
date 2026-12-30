## 1. Tests first
- [x] 1.1 `tests/test-check-pr-body.sh`: recorded do-no-work #254, #256, #250, #274 bodies at stale and matching heads, short, garbage, dirty, repeated and differing heads, CRLF, unset and invalid `PR_HEAD_SHA`, workflow env line

## 2. Code
- [x] 2.1 `check_proof_head` in `scripts/check-pr-body.sh`
- [x] 2.2 `PR_HEAD_SHA` in `.github/workflows/pr-template-check.yml`
- [x] 2.3 `docs/checks.md`, template hint, CHANGELOG.md
- [x] 2.4 All four test files and `openspec validate --all --strict` pass
