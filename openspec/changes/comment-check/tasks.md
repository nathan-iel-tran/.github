## 1. Tests first
- [x] 1.1 tests/test-check-comments.sh: allowed and disallowed fixtures for ts, py, go, sh, plus rs, css, sql and yml; the "this is fine because the API sometimes returns null" case fails

## 2. Checker
- [x] 2.1 scripts/comment-scan.awk: per-language comment detection, allowlist, annotations
- [x] 2.2 scripts/check-comments.sh: diff added lines, file filtering, summary, exit codes

## 3. Workflow
- [x] 3.1 .github/workflows/comment-check.yml reusable workflow with `comments-ok` label skip
- [x] 3.2 ci.yml: run the new tests and dogfood the check on this repo's PRs

## 4. Real-data tuning
- [x] 4.1 Run against recent merged ranges of two fleet repos; fix false positives

## 5. Wrap-up
- [x] 5.1 README (usage, caller snippet, limits, rollout step) and CHANGELOG entry
- [x] 5.2 `openspec validate --all --strict`, both test scripts print all passed
