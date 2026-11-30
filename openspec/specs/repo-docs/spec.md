# repo-docs Specification

## Purpose
How this repo documents itself: the diagram-design diagrams under `docs/diagrams/`, how they are embedded, and what CLAUDE.md must state.
## Requirements
### Requirement: Diagram sources and exports
Every diagram SHALL live in `docs/diagrams/` as an HTML source `<name>.html`, its dark twin `<name>-dark.html`, and the exported `<name>.svg` and `<name>-dark.svg`. The repo root SHALL carry a `.diagram-design` file containing one line, `profile: nuc-homeserver`.

#### Scenario: Every diagram has four files
- **WHEN** a diagram named `fleet-architecture` is present
- **THEN** `docs/diagrams/` holds `fleet-architecture.html`, `fleet-architecture-dark.html`, `fleet-architecture.svg` and `fleet-architecture-dark.svg`

### Requirement: Diagrams embed in both themes
`docs/diagrams.md` SHALL embed each diagram as a `<picture>` whose `<source media="(prefers-color-scheme: dark)">` points at the dark SVG and whose `<img>` points at the light SVG with an `alt` that is a full sentence describing the diagram. The README SHALL embed the fleet architecture diagram the same way and link `docs/diagrams.md`.

#### Scenario: Reader on a dark theme
- **WHEN** a reader whose browser prefers dark opens `docs/diagrams.md`
- **THEN** each diagram renders from its `-dark.svg`

### Requirement: Diagrams match the code
Every node in a diagram SHALL name a file, workflow, input or step that exists in the repo, and the diagrams SHALL contain no private hostnames, addresses, account IDs or internal repo names because the repo is public.

#### Scenario: Renamed script
- **WHEN** `scripts/check-pr-body.sh` is renamed
- **THEN** the diagrams that name it are redrawn in the same PR

### Requirement: CLAUDE.md points at the docs
`CLAUDE.md` SHALL state the repo's purpose, test commands, file layout and OpenSpec rules, and SHALL link `docs/diagrams.md`.

#### Scenario: New contributor opens CLAUDE.md
- **WHEN** an agent reads `CLAUDE.md` first
- **THEN** it finds both test commands and the diagrams link

