## 1. Tests first
- [x] 1.1 `tests/test-check-pr-body.sh`: matching block, real do-no-work #89 mismatch, embedded numbers, decimals, zero counts, several details blocks, no details block, CRLF

## 2. Code
- [x] 2.1 `check_proof_counts` in `scripts/check-pr-body.sh`
- [x] 2.2 `docs/checks.md`, CHANGELOG.md
- [x] 2.3 Replayed against the 10 latest merged do-no-work PR bodies (3 fail, listed in the PR)
- [x] 2.4 `bash tests/test-check-pr-body.sh`, `bash tests/test-check-comments.sh` and `openspec validate --all --strict` pass
