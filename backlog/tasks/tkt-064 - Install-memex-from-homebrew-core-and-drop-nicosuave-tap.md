---
id: TKT-064
title: Install memex from homebrew/core and drop nicosuave/tap
status: Done
assignee: []
created_date: '2026-12-29T23:02:03Z'
updated_date: '2026-12-29T23:03:50Z'
field_updated_at:
  status: '2026-12-29T23:03:50.077Z'
  content: '2026-12-29T23:03:50.077Z'
labels:
  - brewfile
  - estimate:XS
dependencies: []
references:
  - Brewfile:9
  - Brewfile:169
  - https://formulae.brew.sh/formula/memex
modified_files:
  - Brewfile
priority: low
type: chore
ordinal: 61000
workflow_history:
  - at: '2026-12-29T23:02:04Z'
    status: To Do
  - at: '2026-12-29T23:03:33Z'
    from: To Do
    status: In Progress
  - at: '2026-12-29T23:03:50Z'
    from: In Progress
    status: Done
    checked: {ac: [1, 2, 3]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
memex moved from `nicosuave/tap` to homebrew/core. The Brewfile still uses the old tap and name, so refresh prints a rename warning, and `brew bundle cleanup` lists the installed core memex for removal because the names no longer match.

### Evidence (2026-12-29)

- Refresh log: `Formula nicosuave/tap/memex was renamed to memex.`
- The tap ships `tap_migrations.json` with `"memex": "homebrew/core"`.
- Installed memex 0.43.5 already comes from homebrew/core.

### Scope

- The `nicosuave/tap` tap line and the memex formula line in `Brewfile`. The herdr plugin `nicosuave/memex` in `scripts/install-herdr-plugins.sh` is a GitHub repo spec and stays as is.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Brewfile installs memex by its homebrew/core name and has no nicosuave/tap line
- [x] #2 brew bundle with the repo Brewfile prints no memex rename warning
- [x] #3 brew bundle cleanup preview no longer lists memex for removal
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Verified 2026-12-29 on macOS with Homebrew 7.0.24.

- AC1: `Brewfile` has `brew "memex"` and no `nicosuave/tap` line. formulae.brew.sh: tap homebrew/core, not disabled or deprecated, macOS and Linux bottles.
- AC2: the old lines print `Formula nicosuave/tap/memex was renamed to memex.` After the edit, `brew bundle --file=Brewfile` exits 0 and prints no memex warning.
- AC3: `brew bundle cleanup` preview (no `--force`) listed memex, onnxruntime, onnx, protobuf, and re2 before the edit and none of them after it.

The local `nicosuave/tap` clone is still tapped. It is unused and harmless; `brew untap nicosuave/tap` removes it.
<!-- SECTION:NOTES:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Brewfile installs memex from homebrew/core and no longer declares nicosuave/tap.
<!-- SECTION:FINAL_SUMMARY:END -->
