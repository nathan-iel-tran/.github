## ADDED Requirements

### Requirement: Proof head matches the PR head
When the `PR_HEAD_SHA` environment variable is set, the script SHALL read every line of the `## Proof` section (after HTML comments are removed, CRLF as LF) that matches `[0-9]+ ok, [0-9]+ FAIL(, exit [0-9]+)?, head <rest>`. After trimming and lowercasing, `<rest>` SHALL be 7 to 40 hex characters and a prefix of `PR_HEAD_SHA`. All such lines SHALL carry the same SHA. A violation SHALL print one `::error::` line and count one problem. A Proof with no such line SHALL NOT be compared. When `PR_HEAD_SHA` is unset the comparison SHALL be skipped. When it is set but is not 40 (or 64) lowercase hex characters, including empty, the script SHALL fail. The head SHALL be taken only from `PR_HEAD_SHA`, never from the body.

#### Scenario: Stale head
- **WHEN** the Proof line is `50 ok, 0 FAIL, exit 0, head a21da18640c4` and `PR_HEAD_SHA` is `7e4a8229e08a29f49cfe8f37c0fd37491d8ffaa4`
- **THEN** the script prints `::error::'## Proof' head a21da18640c4 is not the PR head` and exits 1

#### Scenario: Matching head, repeated
- **WHEN** the summary line and the `pr-proof:` footer carry the same head, a prefix of `PR_HEAD_SHA`
- **THEN** the check passes

#### Scenario: Two different heads
- **WHEN** the Proof has one line with head `ce171356bd74` and another with `a21da18640c4`
- **THEN** the script reports more than one distinct head and exits 1

#### Scenario: Short, garbage or dirty head
- **WHEN** the head is `ce1713`, `zzzzzzzzzzzz` or `ce171356bd74 (dirty tree)`
- **THEN** the script reports a head that is not a 7 to 40 char hex SHA and exits 1

#### Scenario: Screenshot Proof
- **WHEN** the Proof holds an image and no pr-proof line
- **THEN** the head check passes

#### Scenario: Unusable PR_HEAD_SHA
- **WHEN** `PR_HEAD_SHA` is set to `ce171356bd74` or to the empty string
- **THEN** the script prints an error naming `PR_HEAD_SHA` and exits 1
