---
id: TKT-063
title: Remove the discontinued arc cask from Brewfile
status: To Do
assignee: []
created_date: '2026-12-29T23:02:02Z'
labels:
  - brewfile
  - estimate:XS
dependencies: []
references:
  - Brewfile:138
  - https://formulae.brew.sh/cask/arc
priority: medium
type: chore
ordinal: 60000
workflow_history:
  - at: '2026-12-29T23:02:03Z'
    status: To Do
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Homebrew disabled the `arc` cask on 2026-12-22 because it is discontinued upstream. The installed app keeps working and refresh only warns, but Homebrew does not install disabled casks, so the line breaks `brew bundle` on a new Mac.

### Evidence (2026-12-29)

- Refresh log: `Not upgrading arc, it is disabled because it is discontinued upstream. It was disabled on 2026-12-22.`
- `brew info --json=v2 --cask arc`: `disabled: true`, `disable_reason: discontinued`, no replacement cask.

### Scope

- The `cask "arc"` line in `Brewfile`. Uninstalling Arc from this Mac is out of scope.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Brewfile has no arc cask line
- [ ] #2 brew bundle check passes with the repo Brewfile and the install.sh environment
- [ ] #3 Arc.app is still installed on this Mac
<!-- AC:END -->
