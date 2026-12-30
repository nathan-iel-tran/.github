## ADDED Requirements

### Requirement: Picks a runner for the caller
`.github/workflows/pick-runner.yml` SHALL be callable with `workflow_call` and take inputs `lane` (`heavy` or `light`), `arm64_ok` (boolean, default false), `trusted` (boolean, default true), `threshold_pct` (default 92), `included_minutes` (default 2000) and `ref` (default `main`). It SHALL output `runner`, a JSON string usable as `fromJSON(needs.pick.outputs.runner)`. Self-hosted picks SHALL be arrays such as `["self-hosted","nuc"]`; the hosted pick SHALL be `"ubuntu-latest"`.

#### Scenario: Idle runner in the lane
- **WHEN** an org runner labelled `nuc` is online and not busy and `lane` is `heavy`
- **THEN** `runner` is `["self-hosted","nuc"]`

#### Scenario: Light lane
- **WHEN** `lane` is `light` and a runner labelled `nuc-light` is online and not busy
- **THEN** `runner` is `["self-hosted","nuc-light"]`

#### Scenario: Arm runner for untrusted jobs
- **WHEN** no lane runner is idle, `arm64_ok` is true, `trusted` is false and a runner labelled `oci-a1` is idle
- **THEN** `runner` is `["self-hosted","oci-a1"]`

#### Scenario: Trusted jobs never use the arm runner
- **WHEN** `trusted` is true
- **THEN** `runner` is never `["self-hosted","oci-a1"]`, even when that runner is the only idle one

#### Scenario: All busy, allowance left
- **WHEN** no eligible runner is idle and Actions minutes used this month are under `threshold_pct` percent of `included_minutes`
- **THEN** `runner` is `"ubuntu-latest"`

#### Scenario: All busy, allowance spent
- **WHEN** no eligible runner is idle and minutes used are at or over `threshold_pct` percent of `included_minutes`
- **THEN** `runner` is `["self-hosted","ryzen"]`, which is picked even when no such runner is registered yet

### Requirement: Degrades to today's behaviour
The job SHALL run on `["self-hosted","nuc-light"]`. When `RUNNER_ROUTER_TOKEN` is unset, an API call fails, or its response cannot be parsed, the job SHALL print a `::warning::` annotation naming the cause, SHALL output the lane's self-hosted label (`["self-hosted","nuc"]` for heavy, `["self-hosted","nuc-light"]` for light) and SHALL NOT fail. A billing failure SHALL NOT matter when an idle runner was found.

#### Scenario: The job counts its own runner as idle
- **WHEN** the only `nuc-light` runner is busy because it is running the pick job itself and `lane` is `light`
- **THEN** `runner` is `["self-hosted","nuc-light"]`

#### Scenario: Token stays off command lines
- **WHEN** the job calls the GitHub API
- **THEN** the token is passed to `curl` on standard input, never as a command-line argument

#### Scenario: Invalid input
- **WHEN** `lane`, `threshold_pct` or `included_minutes` is invalid
- **THEN** the pick step fails

#### Scenario: Token missing
- **WHEN** `RUNNER_ROUTER_TOKEN` is empty
- **THEN** a warning says so and `runner` is the lane's self-hosted label

#### Scenario: API error
- **WHEN** the runner list or the billing call returns an HTTP error
- **THEN** a warning names the call and `runner` is the lane's self-hosted label

### Requirement: Decision logic is tested
`scripts/pick-runner.sh` SHALL take the runner-list JSON and the billing JSON as file arguments, and `tests/test-pick-runner.sh` SHALL cover each scenario above with fixture JSON. `ci.yml` SHALL run it.

#### Scenario: Logic changes
- **WHEN** a PR changes `scripts/pick-runner.sh`
- **THEN** CI runs `tests/test-pick-runner.sh`
