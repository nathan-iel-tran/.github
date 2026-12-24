## ADDED Requirements

### Requirement: Proof counts appear in the pasted output
When `## Proof` contains a `<details>` block, the script SHALL take the text before the first `<details>` line of that section as the summary and the text inside all `<details>` blocks of the section as the output. Each count in the summary SHALL appear in the output as a whole number, meaning not adjacent to another digit and not preceded by a dot. A count is a positive number followed by whitespace, at most one word and whitespace, then `ok`, `pass`, `passed`, `passes`, `passing`, `fail`, `failed` or `failing`, case-insensitive, and not preceded by a letter, digit or dot. A zero count SHALL NOT be checked. A missing count SHALL print one `::error::` line that names the numbers and count one problem. A Proof with no `<details>` block SHALL NOT be compared.

#### Scenario: Counts match
- **WHEN** the summary is `36 ok, 0 FAIL, exit 0, head bab89163a411` and the details output holds `pr-proof: 36 ok, 0 FAIL, exit 0, head bab89163a411`
- **THEN** the check passes

#### Scenario: Count not in the output
- **WHEN** the summary is `77 suites pass, 0 FAIL` over a details output that never shows 77 (do-no-work #89)
- **THEN** the script prints `::error::'## Proof' summary claims 77 but the pasted output inside <details> never shows that number` and exits 1

#### Scenario: Number inside a longer number
- **WHEN** the summary is `17 ok` and the output shows only `1700 ok` or `1.7`
- **THEN** the script reports 17 and exits 1

#### Scenario: Zero counts
- **WHEN** the summary is `10 passed, 0 failed` and the output shows `10 passed`
- **THEN** the check passes

#### Scenario: No details block
- **WHEN** the Proof section is `645 ok, 0 FAIL` with no `<details>` block
- **THEN** the counts are not compared
