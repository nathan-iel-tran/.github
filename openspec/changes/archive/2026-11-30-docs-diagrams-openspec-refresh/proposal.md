## Why

The docs describe the checkers in prose only, the specs still name the old `nathanielgtran` org in two places and say CI runs one test script when it runs two, and five finished changes were never archived, so `openspec/specs/` lacked the whole `comment-check` capability. A new reader has no picture of how a fleet repo reaches the checkers.

## What Changes

- Archive the five completed changes (`template-polish`, `pr-hygiene-checks`, `comment-check`, `comment-scan-false-positives`, `org-refs-gh`) so their deltas land in `openspec/specs/`. This adds the `comment-check` and `comment-check-workflow` capabilities.
- Fix stale spec text: org name in the `comment-check-workflow` checkout requirement, the `pr-template-workflow` Repo CI requirement (both test scripts, `labeled`/`unlabeled` triggers), and the `comment-check` scope requirement (a tree is accepted as `<base-ref>`).
- Fill the two `Purpose` placeholders left by archiving and the old org name in the `pr-template` purpose.
- Add a `repo-docs` capability that states the diagram convention (light/dark SVG pairs in `docs/diagrams/`, embedded from `docs/diagrams.md` and the README).
- Add three diagram-design diagrams (fleet architecture, PR body check, comment check) in the `nuc-homeserver` profile, `docs/diagrams.md`, a `.diagram-design` marker, and the top diagram in the README.
- Rewrite `CLAUDE.md` with the layout, commands and a pointer to the diagrams; update `openspec/config.yaml` context.

## Non-goals

- No change to template headings, checker behaviour, exit codes or workflow inputs. No caller sees different results.
- No rollout of `comment-check` to fleet repos.
- No lint configuration is introduced.

## Impact

- Docs and specs only. Callers pinned to an earlier SHA are unaffected; nothing a caller loads changes behaviour.
- No existing PR body or diff newly fails.
