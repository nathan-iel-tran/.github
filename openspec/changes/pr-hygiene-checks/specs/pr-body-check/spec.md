## ADDED Requirements

### Requirement: PR title format
When the `PR_TITLE` environment variable is set, the script SHALL require the title to match `^\[([A-Za-z][A-Za-z0-9]*-[0-9]+|NO-TICKET)\] [a-z]+(\([^)]+\))?!?: .+` and otherwise print an `::error::` line naming the expected shape and count one problem. When `PR_TITLE` is unset the title check SHALL be skipped. An empty `PR_TITLE` SHALL fail.

#### Scenario: Conforming title
- **WHEN** `PR_TITLE` is `[NO-TICKET] feat: add title check` and the body is filled
- **THEN** the script exits 0

#### Scenario: Ticket title with scope and breaking marker
- **WHEN** `PR_TITLE` is `[ABC-12] fix(api)!: reject empty ids`
- **THEN** the title check passes

#### Scenario: Missing brackets around the type
- **WHEN** `PR_TITLE` is `[refactor]: table-drive mockup.copy`
- **THEN** the script reports the title and exits 1

#### Scenario: Ticket without a number
- **WHEN** `PR_TITLE` is `[SEC] fix: tighten headers` or `[SPEND] fix: net worth graph not rendering`
- **THEN** the script reports the title and exits 1

#### Scenario: Title not provided
- **WHEN** `PR_TITLE` is unset
- **THEN** no title error is reported

### Requirement: No attribution or emoji in the body
After HTML comments are stripped, the script SHALL fail a body whose text outside fenced code blocks contains, case-insensitively, `Generated with` followed later on the line by `Claude Code`, or `Co-Authored-By:` followed later on the line by `Claude`, or an emoji in U+1F000-1FAFF or U+2600-27BF. The glyphs U+2610-2612 and U+2713-2718 SHALL NOT count as emoji.

#### Scenario: Claude footer
- **WHEN** the body ends with `Generated with [Claude Code](https://claude.com/claude-code)`
- **THEN** the script reports the attribution and exits 1

#### Scenario: Claude co-author line
- **WHEN** the body contains `Co-Authored-By: Claude <noreply@anthropic.com>`
- **THEN** the script reports the attribution and exits 1

#### Scenario: Emoji in prose
- **WHEN** the What section contains a rocket emoji
- **THEN** the script reports the emoji and exits 1

#### Scenario: Check mark in test output
- **WHEN** the Proof section holds a line `✓ 87 passed` outside a code fence, or an emoji inside a fenced block
- **THEN** the attribution check passes

### Requirement: Why starts with an ID
The first content line of `## Why` SHALL start with an ID, optionally preceded by `[`, a backtick, `*` or `(`: a ticket (`[A-Za-z][A-Za-z0-9]*-[0-9]+`), `NO-TICKET`, or an OpenSpec change id (lowercase kebab-case with at least one hyphen). The ID SHALL end at a character other than a letter, digit, underscore or hyphen, or at the end of the line. An empty or missing Why is reported by the section checks only.

#### Scenario: Ticket ID
- **WHEN** the Why section starts `[ABC-1] users cannot sign in.`
- **THEN** the check passes

#### Scenario: NO-TICKET and change id
- **WHEN** the Why section starts `NO-TICKET. About 25 PRs...` or `pr-hygiene-checks: ...`
- **THEN** the check passes

#### Scenario: Prose first
- **WHEN** the Why section starts `Users cannot sign in.`
- **THEN** the script reports the missing ID and exits 1

### Requirement: Proof is more than a claim
The script SHALL fail when every content line of `## Proof` is only a claim such as `tested locally`, `verified manually`, `works on my machine` (case-insensitive, optional trailing punctuation). A Proof with any other content line SHALL pass this check.

#### Scenario: Claim only
- **WHEN** the Proof section is `Tested locally.`
- **THEN** the script reports the claim and exits 1

#### Scenario: Claim plus evidence
- **WHEN** the Proof section is `Tested locally: 87 ok, 0 FAIL`
- **THEN** the check passes
