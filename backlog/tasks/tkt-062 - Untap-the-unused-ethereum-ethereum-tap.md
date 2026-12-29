---
id: TKT-062
title: Untap the unused ethereum/ethereum tap
status: To Do
assignee: []
created_date: '2026-12-29T23:02:01Z'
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
- [ ] #1 ethereum/ethereum is no longer tapped
- [ ] #2 solidity is still installed from homebrew/core
<!-- AC:END -->
