# Diagrams

Every diagram is a light/dark SVG pair in `docs/diagrams/`, drawn with the diagram-design skill (profile `nuc-homeserver`, set in the root `.diagram-design`). Edit the `.html` source, then export with the skill's `scripts/export_svg.py --system-fonts`. Rules and limits: [checks.md](checks.md).

## Fleet architecture

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="diagrams/fleet-architecture-dark.svg">
  <img alt="A pull request in a fleet repo triggers caller workflows that pin this repo's reusable workflows by commit SHA. The pr-template-check workflow pipes the PR body to check-pr-body.sh and the comment-check workflow runs check-comments.sh on the diff. The pull request template pre-fills new PR bodies." src="diagrams/fleet-architecture.svg">
</picture>

Both workflows check this repo out at the `ref` input into a scratch directory and run the script from there. This repo's own CI does the same with `ref` set to the PR head SHA, so a checker change is tested on itself.

## PR body check

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="diagrams/pr-body-check-dark.svg">
  <img alt="check-pr-body.sh reads the PR body on stdin, strips HTML comments, checks the four required sections, then attribution and emoji, then the title if PR_TITLE is set. It counts every failure; any failure exits 1 with an error line each, otherwise it exits 0." src="diagrams/pr-body-check.svg">
</picture>

## Comment check

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="diagrams/comment-check-dark.svg">
  <img alt="check-comments.sh diffs the base against head and keeps added lines, drops unsupported and generated files, runs comment-scan.awk to classify each added comment, and asks whether each is allowed. Any disallowed comment gets an error annotation and exit 1, otherwise exit 0." src="diagrams/comment-check.svg">
</picture>

A bad or missing ref exits 2 before any of this runs.
