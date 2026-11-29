## ADDED Requirements

### Requirement: Regex literals in ts and js
In ts and js files, a `/` in expression position SHALL start a regex literal, not a comment or division: at line start, or after `(`, `,`, `=`, `:`, `[`, `!`, `&`, `|`, `?`, `{`, `}`, `;`, `=>` or the word `return`. The literal SHALL end at the next unescaped `/` outside a character class, and comment markers inside it SHALL NOT be treated as comments.

#### Scenario: Regex containing a block-comment opener
- **WHEN** an added line is `const r = ps.map(p => /^\*:\/\/\*\.([^/*]+)\/\*$/.exec(p))`
- **THEN** no comment is detected on it or on the lines after it

#### Scenario: Narration after a regex
- **WHEN** a line with a regex literal is followed by a `// ...` narration comment
- **THEN** the narration is flagged

### Requirement: Fleet scanner directives
A comment starting with `public-safety:` SHALL be allowed as a tool directive.

#### Scenario: Marker
- **WHEN** an added line is `# public-safety: allow`
- **THEN** it is allowed

#### Scenario: Prose mentioning the marker
- **WHEN** a comment merely contains the words public-safety later in its text
- **THEN** it is judged as an ordinary comment

### Requirement: Label on a pinned action
In workflows, a trailing comment on a `uses:` line whose ref is a 40-hex SHA SHALL be allowed when it is one short token (for example `v4.2.2`, `main`, a SHA) or `<name> <version>` (for example `do-no-work v1.2.3`).

#### Scenario: Name and version
- **WHEN** an added line is `uses: org/repo/.github/workflows/x.yml@<40-hex> # do-no-work v1.2.3`
- **THEN** it is allowed

#### Scenario: Prose after a pinned action
- **WHEN** the trailing comment on a SHA-pinned `uses:` line is a sentence
- **THEN** it is flagged
