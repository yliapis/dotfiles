---
id: TKT-062
title: Untap the unused ethereum/ethereum tap
status: Done
assignee: []
created_date: '2026-12-29T23:02:01Z'
updated_date: '2026-12-29T23:03:21Z'
field_updated_at:
  status: '2026-12-29T23:03:21.134Z'
  content: '2026-12-29T23:03:21.134Z'
labels:
  - machine-state
  - estimate:XS
dependencies: []
references:
  - https://docs.brew.sh/Tap-Trust
priority: low
type: chore
ordinal: 59000
workflow_history:
  - at: '2026-12-29T23:02:02Z'
    status: To Do
  - at: '2026-12-29T23:02:50Z'
    from: To Do
    status: In Progress
  - at: '2026-12-29T23:03:21Z'
    from: In Progress
    status: Done
    checked: {ac: [1, 2]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
`ethereum/ethereum` is tapped on this Mac, is not in the Brewfile, and has no installed formula. Homebrew ignores it as untrusted and prints a tap-trust warning on every refresh.

### Evidence (2026-12-29)

- No `INSTALL_RECEIPT.json` in the Cellar names `ethereum/ethereum` as its source tap. The installed `solidity` comes from homebrew/core.

### Scope

- Machine state only: `brew untap ethereum/ethereum`. No Brewfile change.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 ethereum/ethereum is no longer tapped
- [x] #2 solidity is still installed from homebrew/core
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Verified 2026-12-29 on macOS with Homebrew 7.0.24.

- Precheck: no formula or cask receipt named `ethereum/ethereum` as its source tap.
- AC1: `brew untap ethereum/ethereum` exited 0 and `brew tap` no longer lists it.
- AC2: solidity 0.9.0 has source tap `homebrew/core`; `solc --version` runs.
<!-- SECTION:NOTES:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Removed the unused ethereum/ethereum tap. Brewfile unchanged.
<!-- SECTION:FINAL_SUMMARY:END -->
