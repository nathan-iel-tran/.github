## 1. Tests first
- [x] 1.1 Add cases to tests/test-check-pr-body.sh: real failing titles, conforming titles, Claude footer, Claude co-author, emoji, Why without ID, claim-only Proof, and passing counterparts

## 2. Checker
- [x] 2.1 Add check_title, check_attribution, check_why_id and check_proof_claim to scripts/check-pr-body.sh (bash 3.2 and BSD grep/awk safe)

## 3. Workflow
- [x] 3.1 Pass PR_TITLE through env in pr-template-check.yml and test that callers trigger on `edited`

## 4. Wrap-up
- [x] 4.1 CHANGELOG entry and README section (checks plus pin-bump rollout)
- [x] 4.2 `openspec validate --all --strict` and `bash tests/test-check-pr-body.sh` print all passed
