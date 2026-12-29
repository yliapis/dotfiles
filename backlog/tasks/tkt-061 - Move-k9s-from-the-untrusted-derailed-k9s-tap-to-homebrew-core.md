---
id: TKT-061
title: Move k9s from the untrusted derailed/k9s tap to homebrew/core
status: To Do
assignee: []
created_date: '2026-12-29T23:02:00Z'
labels:
  - brewfile
  - machine-state
  - estimate:XS
dependencies: []
references:
  - Brewfile:192
  - https://docs.brew.sh/Tap-Trust
priority: medium
type: chore
ordinal: 58000
workflow_history:
  - at: '2026-12-29T23:02:01Z'
    status: To Do
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
The Brewfile already asks for homebrew/core `k9s`, but this Mac still has the copy installed from `derailed/k9s`. Homebrew ignores untrusted taps, so refresh never upgrades it and prints a tap-trust warning on every run. `brew bundle` counts the old copy as satisfied, so nothing reports the stale version.

### Evidence (2026-12-29)

- Installed: k9s 0.50.18, `INSTALL_RECEIPT.json` source tap `derailed/k9s`. homebrew/core stable: 0.60.0.
- `Refusing to load formula derailed/k9s/k9s from untrusted tap derailed/k9s.`

### Scope

- Machine state only: uninstall k9s, untap `derailed/k9s`, install k9s from homebrew/core. No Brewfile change.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 The installed k9s comes from homebrew/core at the current stable version
- [ ] #2 derailed/k9s is no longer tapped
- [ ] #3 k9s version runs and Brewfile k9s is still reported as satisfied
<!-- AC:END -->
