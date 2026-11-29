## 1. Tests first
- [x] 1.1 Failing cases: regex after `=>` containing `/*`, `public-safety: allow`, pinned `uses:` with a label; plus negatives that still flag narration

## 2. Scanner
- [x] 2.1 regex literal start after `=>`
- [x] 2.2 `public-safety:` directive
- [x] 2.3 pinned `uses:` trailing version or ref label

## 3. Wrap-up
- [x] 3.1 README, CHANGELOG fix-2
- [x] 3.2 `openspec validate --all --strict`, test script prints all passed, shellcheck
