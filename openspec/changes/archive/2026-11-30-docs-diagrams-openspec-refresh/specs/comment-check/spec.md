## MODIFIED Requirements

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
