## ADDED Requirements

### Requirement: Proof head matches the PR head
When the `PR_HEAD_SHA` environment variable is set, the script SHALL read every line of the `## Proof` section (after HTML comments are removed, CRLF as LF) that matches `[0-9]+ ok, [0-9]+ FAIL(, exit [0-9]+)?, head <rest>`, matched case-insensitively with runs of whitespace (no-break spaces and `&nbsp;` included) as one space, an optional colon after `head`, and a line ending in `head` joined with the next line. After trimming, lowercasing and dropping leading `*`, backtick and `_` characters, the leading run of hex characters in `<rest>` (the SHA) SHALL be 7 to 40 long, SHALL be followed by a non-alphanumeric character or the end of the line, and SHALL be a prefix of `PR_HEAD_SHA`. Text after the SHA is allowed (a closing `**` or backtick, a period, `(tests/foo.sh)`) except `dirty`, which fails. All such lines SHALL carry the same SHA; a short SHA and a longer SHA of which it is a prefix count as one. A violation SHALL print one `::error::` line and count one problem. A Proof with no such line SHALL NOT be compared. When `PR_HEAD_SHA` is unset the comparison SHALL be skipped. When it is set but is not 40 (or 64) lowercase hex characters, including empty, the script SHALL fail. The head SHALL be taken only from `PR_HEAD_SHA`, never from the body.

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

#### Scenario: Same render, different bytes
- **WHEN** a stale head is written with doubled spaces, `head: <sha>`, `3 OK, 0 fail`, a no-break space or `&nbsp;` before the SHA, or `head` at the end of a line and the SHA on the next
- **THEN** the script still compares it and reports the stale head

#### Scenario: Formatting around a correct head
- **WHEN** the head is `**ce171356bd74**`, `` `ce171356bd74` ``, `ce171356bd74.` or `ce171356bd74 (tests/foo.sh)`
- **THEN** the check passes

#### Scenario: Short and full SHA of one commit
- **WHEN** one line carries `ce171356bd74` and another the full SHA that starts with it
- **THEN** they count as one head and the check passes

#### Scenario: Screenshot Proof
- **WHEN** the Proof holds an image and no pr-proof line
- **THEN** the head check passes

#### Scenario: Unusable PR_HEAD_SHA
- **WHEN** `PR_HEAD_SHA` is set to `ce171356bd74` or to the empty string
- **THEN** the script prints an error naming `PR_HEAD_SHA` and exits 1
