## Why

The fleet comment sweep hit three false positives in the scanner:

- A JS regex literal containing `/*` after `=>` (`.map(p => /^\*:\/\/\*\.([^/*]+)\/\*$/.exec(p))`, chrome-cookie-extractor `extension/background.js`) opened a block comment and flagged about 500 following lines.
- `# public-safety: allow` markers, which are directives for a fleet scanner, were flagged.
- A trailing label after a SHA-pinned action (`@<sha> # do-no-work <sha>`, `@<sha> # v4.2.2`) was flagged unless it was a bare version tag.

## What Changes

- `comment-scan.awk`: a `/` after `=>` is in expression position, so it starts a regex literal.
- `comment-scan.awk`: `public-safety:` comments are tool directives.
- `comment-scan.awk`: in workflows, a trailing comment on a `uses:` line pinned to a 40-hex SHA is allowed when it is one short token or `<name> <version>`.
- Tests: a positive and a negative case for each.

## Non-goals

- A full JS tokenizer. Regex detection stays the existing previous-character heuristic.
- Allowing prose after a pinned action.

## Impact

- Specs: `comment-check` (added requirements).
- Code: `scripts/comment-scan.awk`, `tests/test-check-comments.sh`, `README.md`, `CHANGELOG.md`.
