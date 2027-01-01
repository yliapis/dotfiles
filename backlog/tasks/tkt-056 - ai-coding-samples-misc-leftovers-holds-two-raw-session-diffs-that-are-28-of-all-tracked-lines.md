---
id: TKT-056
title: >-
  ai-coding/samples/misc-leftovers holds two raw session diffs that are 28% of
  all tracked lines
status: Done
assignee: []
created_date: '2026-09-08T21:40:00Z'
updated_date: '2027-01-01T08:39:09Z'
field_updated_at:
  status: '2027-01-01T08:39:09.249Z'
  content: '2027-01-01T08:39:09.249Z'
labels:
  - ai-coding
  - samples
  - estimate:XS
  - critique-visual-2026-07-24
dependencies: []
references:
  - docs/reports/repo-critique-visualizations-2026-07-24.html:338-369
  - docs/reports/repo-critique-visualizations-2026-07-24.html:562
  - ai-coding/samples/misc-leftovers/README.md
priority: medium
type: chore
ordinal: 54000
workflow_history:
  - at: '2027-01-01T08:39:09Z'
    from: To Do
    status: Done
    checked: {ac: [1, 2]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
`ai-coding/samples/misc-leftovers/` archives two raw `.diff` dumps from a worktree-cleanup pass: `dotfiles-pre-symlink-3c99292.diff` (23,880 lines, 1.35 MB) and `dual-licensing/full.diff` (4,000 lines). Together they are 27,880 of 99,033 tracked lines (28%; 47.6% when the critique ran). Git history preserves them if deleted, and the directory's own README already records what they were.

### Evidence (main @ 225cbf2, 2026-09-08)

- `git ls-files | xargs wc -l`: the two diffs are the largest tracked files by a factor of 20 over the largest hand-written file.
- `ai-coding/samples/misc-leftovers/README.md` describes both as historical artifacts whose source branches were deleted.
- No file under `ai-coding/samples/` states what belongs there; the other seven sample directories hold curated excerpts.

### Provenance

Visual critique 2026-07-24 (finding 02 "ballast", recommendation 2: "Delete the leftovers ... Add a samples policy: excerpts in, raw session dumps out").

### Scope

- `ai-coding/samples/misc-leftovers/`; a short samples policy note (in `ai-coding/samples/README.md` or `AGENTS.md`).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 The two raw .diff files are removed from the tree; the misc-leftovers README (or the commit message) names the last commit that contains them
- [x] #2 A samples policy states what may be committed under ai-coding/samples/ (curated excerpts) and what may not (raw session dumps, full diffs)
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Verified 2027-01-01 on the staged tree.

- AC1: `git ls-files '*.diff'` returns nothing. `git show 7c725fd:<path>` still returns both files (23,880 and 4,000 lines), and the misc-leftovers README names 7c725fd as the last commit that contains them.
- AC2: `ai-coding/samples/README.md` states what to commit (selected drafts or variants) and what not to (raw session dumps, transcripts, full diffs, near-identical copies).
- `make mirrors-check`, `make skills-index-check`, and `make commands-index-check` pass.
<!-- SECTION:NOTES:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Removed the two raw session diffs (27,880 lines) and added a samples policy. Kept the dual-licensing CONTRIBUTING.md, which is the readable record of that idea.
<!-- SECTION:FINAL_SUMMARY:END -->
