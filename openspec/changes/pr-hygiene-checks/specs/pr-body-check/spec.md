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
After HTML comments and fenced code blocks are removed, the script SHALL fail a body that has a line starting (after whitespace, `>` and non-alphanumeric characters such as an emoji) with `Generated with` followed later on the line by `Claude Code`, or a line starting with `Co-Authored-By:` followed later on the line by `Claude`, case-insensitively, or an emoji. A mention of these phrases mid-line or in inline code SHALL NOT fail. Emoji are U+1F000-1FAFF, U+2600-26FF except the ballot boxes U+2610-2612, and the dingbat emoji (for example U+2705, U+2728, U+274C, U+2764). Terminal glyphs such as U+2713-2718, U+276F and U+279C SHALL NOT count. A fence closes only on a line of the same character and at least the opening length; an unclosed fence SHALL NOT hide the lines after it. CRLF bodies SHALL behave as LF. When `PR_TITLE` is set the emoji rule applies to it too.

#### Scenario: Claude footer
- **WHEN** a line of the body is `Generated with [Claude Code](https://claude.com/claude-code)`, anywhere in the body
- **THEN** the script reports the attribution and exits 1

#### Scenario: Claude co-author line
- **WHEN** the body contains a line `Co-Authored-By: Claude <noreply@anthropic.com>`
- **THEN** the script reports the attribution and exits 1

#### Scenario: Mention in prose
- **WHEN** the What section says the check rejects a `Generated with ... Claude Code` footer in inline code
- **THEN** the attribution check passes

#### Scenario: Emoji in prose or title
- **WHEN** the What section or the title contains a rocket emoji
- **THEN** the script reports the emoji and exits 1

#### Scenario: Terminal glyphs
- **WHEN** the Proof section holds `❯ 87 passed` or `✓ 87 passed` outside a code fence, or an emoji inside a fenced block
- **THEN** the attribution check passes

#### Scenario: Unclosed fence
- **WHEN** a stray ``` opens a fence that never closes and a footer follows it
- **THEN** the script reports the footer and exits 1

### Requirement: Why starts with an ID
The first content line of `## Why` SHALL start with an ID, optionally preceded by whitespace, list markers or `>`, then `[`, a backtick, `*` or `(` (so `[ABC-1](url)` passes): a ticket (`[A-Za-z][A-Za-z0-9]*-[0-9]+`), `NO-TICKET`, or an OpenSpec change id (lowercase kebab-case with at least one hyphen). The ID SHALL end at a character other than a letter, digit, underscore or hyphen, or at the end of the line. An empty or missing Why is reported by the section checks only.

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
