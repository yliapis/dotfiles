---
id: TKT-063
title: Remove the discontinued arc cask from Brewfile
status: Done
assignee: []
created_date: '2026-12-29T23:02:02Z'
updated_date: '2026-12-29T23:03:33Z'
field_updated_at:
  status: '2026-12-29T23:03:33.491Z'
  content: '2026-12-29T23:03:33.491Z'
labels:
  - brewfile
  - estimate:XS
dependencies: []
references:
  - Brewfile:138
  - https://formulae.brew.sh/cask/arc
modified_files:
  - Brewfile
priority: medium
type: chore
ordinal: 60000
workflow_history:
  - at: '2026-12-29T23:02:03Z'
    status: To Do
  - at: '2026-12-29T23:03:21Z'
    from: To Do
    status: In Progress
  - at: '2026-12-29T23:03:33Z'
    from: In Progress
    status: Done
    checked: {ac: [1, 2, 3]}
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
- [x] #1 Brewfile has no arc cask line
- [x] #2 brew bundle check passes with the repo Brewfile and the install.sh environment
- [x] #3 Arc.app is still installed on this Mac
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Verified 2026-12-29 on macOS with Homebrew 7.0.24.

- AC1: `grep -c '"arc"' Brewfile` prints 0.
- AC2: `brew bundle check --verbose --file=Brewfile` with `HOMEBREW_NO_UPGRADE_AUTO_UPDATES_CASKS=1`: `The Brewfile's dependencies are satisfied.`, exit 0.
- AC3: `/Applications/Arc.app` exists and `brew list --cask` still lists arc.

While arc stays installed as a cask, `brew upgrade` keeps printing the disabled warning. `brew uninstall --cask arc` ends it.
<!-- SECTION:NOTES:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Removed the arc cask line so brew bundle works on a new Mac. The installed app is untouched.
<!-- SECTION:FINAL_SUMMARY:END -->
