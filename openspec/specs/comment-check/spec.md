# comment-check Specification

## Purpose
`scripts/check-comments.sh` and `scripts/comment-scan.awk` enforce the fleet policy of no comments by default: they inspect only the lines a PR adds and fail each comment outside a small allowlist (license headers, public API docs, linked constraints, ticketed TODOs, reasoned suppressions, tool directives).
## Requirements
### Requirement: Scope of inspection
`scripts/check-comments.sh <base-ref> [<head-ref>]` SHALL inspect only lines added by `git diff <base-ref>...<head-ref>` (head defaults to `HEAD`) in files that are added, modified or renamed. When `<base-ref>` is a tree rather than a commit, such as the empty tree `4b825dc642cb6eb9a060e54bf8d69288fbee4904`, it SHALL diff the tree against `<head-ref>` directly, so every line of every scanned file counts as added. It SHALL scan ts, tsx, js, jsx, mjs, cjs, mts, cts, py, go, sh, bash, css, sql and rs files, and yml/yaml files under `.github/workflows/`. It SHALL skip generated or vendored paths (node_modules, vendor, dist, build, .next, coverage, testdata, `__generated__`, `*.min.js`, `*.min.css`, `*.pb.go`, `*_gen.go`, `*.gen.*`, `*.generated.*`, `*.d.ts`, lockfiles) and any file whose first 5 lines carry a generated header. It SHALL NOT flag a comment on a line the diff did not add. A missing argument, an unknown head or base ref, or a commit base with no merge base SHALL exit 2.

#### Scenario: Old comment untouched
- **WHEN** a file already has a narrating comment and the PR edits another line
- **THEN** the check passes

#### Scenario: Unsupported file
- **WHEN** a PR adds a comment to a Markdown file
- **THEN** the check passes

#### Scenario: Bad base
- **WHEN** the base ref does not exist
- **THEN** the script exits 2 with an error

#### Scenario: Whole-repo scan
- **WHEN** the base is the empty tree and a file holds `// loop over the items`
- **THEN** the check fails on that line

### Requirement: Comment detection
The checker SHALL detect full-line comments and trailing comments for each language: `//` and `/* */` (ts, js, go, rs, css), `--` and `/* */` (sql), `#` (py, sh, yml), Python triple-quoted strings used as standalone statements, and block comments spanning lines. It SHALL NOT treat as comments: comment markers inside single-line strings, `://` in URLs, shell heredoc bodies, multi-line shell strings, YAML block scalars (`run: |`), Go raw strings and JS template literals, or Python triple-quoted strings that are part of an expression.

#### Scenario: Marker inside a string
- **WHEN** an added line is `const u = "http://example.com/#a"`
- **THEN** it is not a comment

#### Scenario: Heredoc body
- **WHEN** an added shell heredoc body contains lines beginning with `#`
- **THEN** they are not reported

### Requirement: Allowed comments
The checker SHALL allow: a shebang on line 1; a run of comment lines in the first 40 lines containing `Copyright`, `SPDX-License-Identifier` or `Licensed under`; generated-file headers (`Code generated`, `DO NOT EDIT`, `@generated`); a comment line containing an `http://` or `https://` link, plus the other lines of its comment run when the run is at most 3 lines; TODO, FIXME, XXX or HACK (whole words) carrying a ticket id (`ABC-123` or `#123`, with word boundaries; keys such as UTF, SHA, ISO, RFC are not tickets); doc comments followed directly by a declaration line (keyword, method or property signature; `/** */` in ts/js, `///` and `//!` in rs, Python docstrings as the first statement of a module, def or class or directly after an assignment, Go comment runs directly above an exported declaration, or an exported field or const entry inside a type, const or var block, or above `package`); lint suppressions that give a reason; tool directives that take no reason (suppressions and directives are recognised only at the start of the comment text); and, in workflows, a trailing yml comment that is only a version tag. Python triple-quoted strings that are call arguments, list items or followed by `,` or `)` SHALL be strings, not comments.

A suppression gives a reason when text follows the codes: `eslint-disable... -- reason`, `@ts-expect-error reason`, `@ts-ignore reason`, `# noqa: X reason`, `# type: ignore[x] reason`, `//nolint:x // reason`, `# shellcheck disable=SCxxxx reason`, `biome-ignore rule: reason`.

#### Scenario: JSDoc on an export
- **WHEN** a `/** ... */` block sits directly above `export function f()`
- **THEN** it is allowed

#### Scenario: Go doc comment
- **WHEN** `// Load reads the config.` sits directly above `func Load()`
- **THEN** it is allowed

#### Scenario: Suppression without reason
- **WHEN** an added line is `// eslint-disable-next-line no-console`
- **THEN** it is reported as a suppression needing a reason

#### Scenario: Long run with one link
- **WHEN** a five-line comment run has a link on its first line only
- **THEN** the lines without a link are reported

#### Scenario: Vendor constraint with link
- **WHEN** a comment says the endpoint rejects empty bodies and links the vendor docs
- **THEN** it is allowed

### Requirement: Disallowed comments
Any other added comment SHALL fail. This includes narration, banners (a run of three or more `-`, `=`, `#`, `*`, `~`), commented-out code, prose explaining our own code, TODO or FIXME without a ticket id, and a doc-style block that is not attached to a following line. Empty comment lines SHALL NOT be reported on their own.

#### Scenario: Justification comment
- **WHEN** an added line is `// this is fine because the API sometimes returns null`
- **THEN** the check fails on that line

#### Scenario: TODO without ticket
- **WHEN** an added line is `# TODO: tidy this`
- **THEN** the check fails with a message asking for a ticket id

### Requirement: Output and exit codes
For each offending line the checker SHALL print `::error file=<path>,line=<n>::<message>`, then a summary naming the count, how to fix it and the `comments-ok` override, and exit 1. With no offending lines it SHALL print a passing message and exit 0.

#### Scenario: Annotation format
- **WHEN** line 3 of `src/a.ts` is a disallowed comment
- **THEN** the output contains `::error file=src/a.ts,line=3::`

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

