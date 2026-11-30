## 1. OpenSpec

- [x] 1.1 Archive the five completed changes so `comment-check` and `comment-check-workflow` specs exist
- [x] 1.2 Write this change with spec deltas and run `openspec validate docs-diagrams-openspec-refresh --strict`
- [x] 1.3 Fill the `Purpose` placeholders in `comment-check` and `comment-check-workflow`, and the org name in `pr-template` (Purpose text is not a requirement, so a delta cannot carry it)

## 2. Diagrams

- [x] 2.1 Add `.diagram-design` with `profile: nuc-homeserver`
- [x] 2.2 Draw `fleet-architecture`, `pr-body-check` and `comment-check` as light and dark HTML, export SVG, render-check both
- [x] 2.3 Add `docs/diagrams.md`

## 3. Docs

- [x] 3.1 Rewrite `CLAUDE.md` (purpose, stack, commands, layout, diagrams pointer, OpenSpec rules)
- [x] 3.2 Shorten `README.md`, embed the top diagram, link `docs/diagrams.md`; keep the caller snippets the tests grep for
- [x] 3.3 Update `openspec/config.yaml` context
- [x] 3.4 Add the CHANGELOG entry

## 4. Ship

- [x] 4.1 Run both test scripts, `openspec validate --all --strict`
- [x] 4.2 Archive this change, validate again, open the PR
