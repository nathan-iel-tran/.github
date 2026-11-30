# pr-body-check Specification

## Purpose
`scripts/check-pr-body.sh` decides whether a PR body honours the fleet template: every required section must be present and hold real content. It is the single implementation behind the `pr-template` check in the fleet repos.
## Requirements
### Requirement: Input and exit status
The script SHALL read the PR body from the file named by its first argument, or from stdin when no argument is given. It SHALL exit 0 and print `PR body passes the template check` when every required section is present and non-empty, and SHALL exit 1 otherwise. A body file that cannot be read SHALL make it exit non-zero without printing a pass message.

#### Scenario: Body supplied on stdin
- **WHEN** a body with all four required sections filled is piped to the script
- **THEN** it prints `PR body passes the template check` and exits 0

#### Scenario: Body supplied as a file
- **WHEN** the script is given the path of a file holding a body with all four required sections filled
- **THEN** it prints `PR body passes the template check` and exits 0

#### Scenario: Body file does not exist
- **WHEN** the script is given a path that does not exist
- **THEN** it exits non-zero and does not print the pass message

### Requirement: Required sections
The script SHALL require the sections `What`, `Why`, `Proof` and `Risk + rollback`. `Checklist` and any other section SHALL NOT be required.

#### Scenario: Missing section
- **WHEN** a body has no `## Proof` section
- **THEN** the script prints `::error::PR body is missing the '## Proof' section` and exits 1

#### Scenario: Empty body
- **WHEN** the body is empty
- **THEN** the script reports all four sections as missing, ends with `PR body fails the template check (4 problem(s)).` and a link to the template, and exits 1

#### Scenario: Checklist omitted
- **WHEN** a body has the four required sections filled and no `## Checklist`
- **THEN** the script exits 0

#### Scenario: Every problem is reported
- **WHEN** a body has one required section missing and another empty
- **THEN** the script prints one `::error::` line for each and the failure summary counts both

### Requirement: Heading matching
A section heading SHALL be a line that starts with `##` followed by whitespace, and the heading text, after trailing whitespace is trimmed, SHALL equal the required name compared case-insensitively. Headings at other levels, headings without a space after `##`, indented headings and headings with extra words SHALL NOT match.

#### Scenario: Case-insensitive heading
- **WHEN** a body uses `## proof` instead of `## Proof`
- **THEN** the section is found and judged on its content

#### Scenario: Trailing whitespace on a heading
- **WHEN** a body uses `## Proof` followed by trailing spaces
- **THEN** the section is found

#### Scenario: Wrong heading level
- **WHEN** a body uses `### Proof` instead of `## Proof`
- **THEN** the script reports the Proof section as missing

#### Scenario: Heading with extra words
- **WHEN** a body uses `## Proof of work`
- **THEN** the script reports the Proof section as missing

#### Scenario: Heading without a space
- **WHEN** a body uses `##Proof`
- **THEN** the script reports the Proof section as missing

#### Scenario: Indented heading
- **WHEN** a body indents `## Proof` by a space
- **THEN** the script reports the Proof section as missing

### Requirement: Section content
A section's content SHALL be every non-blank line after its heading up to the next `## ` heading or the end of the body, except skeleton lines. A line of only whitespace SHALL NOT count as content. A skeleton line is, after comments are stripped and surrounding whitespace is trimmed, one that is only an opening `<details>` tag, a closing `</details>` tag, the template's own `<summary>Full output</summary>` element (any other summary text is content, so a result written in the summary counts), a code fence marker (three backticks or tildes with an optional language word), or a bold label ending in a colon with nothing after it, such as `**Risk:**`. Skeleton lines SHALL NOT count as content. A section with no content SHALL be reported as `::error::'## <name>' is empty` and fail the check. Deeper headings such as `###` SHALL be content, not section boundaries.

#### Scenario: Whitespace-only section
- **WHEN** the Proof section holds only spaces
- **THEN** the script reports `'## Proof' is empty` and exits 1

#### Scenario: Sub-heading counts as content
- **WHEN** the Proof section holds a `### Run` heading and a line of output
- **THEN** the section is non-empty and the check passes

#### Scenario: Next heading ends the section
- **WHEN** the Proof heading is followed directly by `## Risk + rollback`
- **THEN** Proof is reported empty, and the Risk + rollback content is not credited to it

#### Scenario: Repeated heading
- **WHEN** a body has a filled `## Proof` and a later empty `## Proof`
- **THEN** the contents are combined and the check passes

#### Scenario: Skeleton-only Proof
- **WHEN** the Proof section holds only `<details>`, `<summary>Full output</summary>`, an empty code fence and `</details>`
- **THEN** the script reports `'## Proof' is empty` and exits 1

#### Scenario: Skeleton-only Risk and rollback
- **WHEN** the Risk + rollback section holds only `**Risk:**` and `**Rollback:**`
- **THEN** the script reports `'## Risk + rollback' is empty` and exits 1

#### Scenario: Filled details block
- **WHEN** the Proof section has a result line and a details block with output inside the fence
- **THEN** the check passes

#### Scenario: Label with text
- **WHEN** a Risk + rollback line is `**Risk:** low`
- **THEN** the line counts as content and the section passes

#### Scenario: Old-style plain text
- **WHEN** Proof and Risk + rollback hold plain sentences with no skeleton
- **THEN** the check passes

### Requirement: HTML comments are not content
Before sections are located, the script SHALL strip HTML comments, including comments spanning several lines. Text outside a comment on the same line SHALL still count as content. A heading inside a comment SHALL NOT be a heading. An unterminated `<!--` SHALL hide the rest of the body.

#### Scenario: Template hint only
- **WHEN** the Proof section holds only the template's HTML comment hint
- **THEN** the script reports `'## Proof' is empty`

#### Scenario: Multi-line comment only
- **WHEN** the Proof section holds only a comment spanning several lines
- **THEN** the script reports `'## Proof' is empty`

#### Scenario: Text after an inline comment
- **WHEN** a Proof line is `<!-- hint --> pytest: 12 passed`
- **THEN** the line counts as content and the section passes

#### Scenario: Heading inside a comment
- **WHEN** the only `## Proof` heading in the body sits inside an HTML comment
- **THEN** the script reports the Proof section as missing

#### Scenario: Unterminated comment
- **WHEN** a body contains `<!--` with no closing `-->` inside the Proof section
- **THEN** everything after the opening is dropped, so the Proof section is empty and later sections are reported missing

### Requirement: Line endings
The script SHALL treat CRLF line endings the same as LF.

#### Scenario: CRLF body
- **WHEN** a filled body uses CRLF line endings
- **THEN** the script exits 0

### Requirement: Untouched template fails
A body identical to `PULL_REQUEST_TEMPLATE.md` SHALL fail the check.

#### Scenario: Author submits the template unedited
- **WHEN** the PR body is the unedited template
- **THEN** the script exits 1 with an empty-section error for each required section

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

