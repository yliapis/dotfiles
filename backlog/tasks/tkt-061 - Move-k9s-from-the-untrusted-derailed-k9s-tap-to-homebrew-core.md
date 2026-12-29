---
id: TKT-061
title: Move k9s from the untrusted derailed/k9s tap to homebrew/core
status: Done
assignee: []
created_date: '2026-12-29T23:02:00Z'
updated_date: '2026-12-29T23:03:20Z'
field_updated_at:
  status: '2026-12-29T23:02:50.313Z'
  content: '2026-12-29T23:03:20.875Z'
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
  - at: '2026-12-29T23:02:28Z'
    from: To Do
    status: In Progress
  - at: '2026-12-29T23:02:50Z'
    from: In Progress
    status: Done
    checked: {ac: [1, 2, 3]}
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
- [x] #1 The installed k9s comes from homebrew/core at the current stable version
- [x] #2 derailed/k9s is no longer tapped
- [x] #3 k9s version runs and Brewfile k9s is still reported as satisfied
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Verified 2026-12-29 on macOS with Homebrew 7.0.24. The bottle was fetched before the uninstall.

- AC1: `INSTALL_RECEIPT.json` shows source tap `homebrew/core`, version 0.60.0, equal to the current stable in `brew info`.
- AC2: `brew tap` has no derailed entry; `brew untap derailed/k9s` exited 0.
- AC3: `k9s version` prints 0.60.0 and exits 0; `brew bundle check` on `brew "k9s"` is satisfied.
- Side effect: `brew uninstall` autoremoved the orphaned formula `highway` 1.4.0. No installed receipt lists it as a dependency.
- Correction: an earlier version of this note said `brew missing` was clean. It reports `gcloud-cli: python@3.11`. That comes from the old gcloud-cli 575.0.0 receipt and is not related to this ticket; `gcloud --version` exits 0 on its own Python 3.14.
<!-- SECTION:NOTES:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Replaced k9s 0.50.18 from derailed/k9s with 0.60.0 from homebrew/core and removed the tap. Brewfile unchanged.
<!-- SECTION:FINAL_SUMMARY:END -->
