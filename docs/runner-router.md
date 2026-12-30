# Runner router

`pick-runner.yml` is a reusable workflow whose one job decides which runner the caller's real jobs use. A job's `runs-on` is fixed when the workflow is written, so this job runs first and hands the label to the others.

## Order

1. An idle self-hosted org runner: label `nuc` for `lane: heavy`, `nuc-light` for `lane: light`. Idle means `status` is `online` and `busy` is `false`. Then `oci-a1` (Oracle Arm), only when `arm64_ok: true` and `trusted: false`.
2. `ubuntu-latest`, while this month's Actions minutes used are under `threshold_pct` percent of `included_minutes` (defaults 92 and 2000).
3. `["self-hosted","ryzen"]`, the owner's desktop. It is a trusted machine, so any caller may land there. Its runner pool may not exist yet; the pick is still correct, and a job routed there queues until a runner with that label registers.

`oci-a1` is not registered yet; until it is, step 1 never picks it. A `trusted: true` job (the default; it may use secrets) never runs on `oci-a1`.

## Output

`runner` is a JSON string: `["self-hosted","nuc"]`, `["self-hosted","nuc-light"]`, `["self-hosted","oci-a1"]`, `"ubuntu-latest"` or `["self-hosted","ryzen"]`. Use it as `runs-on: ${{ fromJSON(needs.pick.outputs.runner) }}`.

## The pick job

It runs on `["self-hosted","nuc-light"]`: a hosted runner would bill a minimum of one minute per job and spend the allowance it is protecting. It downloads `scripts/pick-runner.sh` at `ref`, calls `GET /orgs/{org}/actions/runners` (paged, 100 a page) and `GET /organizations/{org}/settings/billing/usage?year=&month=`, and sums `quantity` of the usage items whose `product` is `actions` and `unitType` is `Minutes`. That is gross minutes before the included allowance is deducted, which is what the threshold compares against. Billing is only read when no self-hosted runner is idle. The runner needs `jq`.

## Token

The org secret `RUNNER_ROUTER_TOKEN` is a read-only fine-grained token owned by the org, with organization permissions Self-hosted runners: Read and Administration: Read (the billing usage report needs an org administrator). GitHub's reference pages do not name the fine-grained permission for either endpoint, so check the token before the pilot:

```
curl -fsS -H "Authorization: Bearer $TOKEN" "https://api.github.com/orgs/<org>/actions/runners?per_page=1"
curl -fsS -H "Authorization: Bearer $TOKEN" "https://api.github.com/organizations/<org>/settings/billing/usage?year=2026&month=12"
```

Callers must pass it: `secrets: inherit`, or `secrets: RUNNER_ROUTER_TOKEN: ${{ secrets.RUNNER_ROUTER_TOKEN }}`. The org secret must be visible to the caller's repo.

## Failure behaviour

A missing token, an HTTP error, an unparseable response, a truncated runner list or a missing `jq` prints a `::warning::` annotation with the cause and returns the lane's self-hosted label (`["self-hosted","nuc"]` or `["self-hosted","nuc-light"]`), which is what callers hardcode today. The pick job does not fail. An invalid `lane` fails the job.

## Tests

`bash tests/test-pick-runner.sh` runs `scripts/pick-runner.sh` against fixture JSON in `tests/fixtures/pick-runner/`.
