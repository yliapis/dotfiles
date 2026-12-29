---
id: TKT-065
title: Decide how Brewfile tracks Cursor after its rename to grok-build-app
status: In Progress
assignee: []
created_date: '2026-12-29T23:02:04Z'
updated_date: '2026-12-29T23:04:24Z'
field_updated_at:
  status: '2026-12-29T23:04:24.463Z'
labels:
  - brewfile
  - needs-decision
  - estimate:XS
dependencies: []
references:
  - Brewfile:176
  - install.sh:74-81
  - ai-coding/plugins/dotfiles-dev/skills/manage-packages/references/managers.md
priority: medium
type: chore
ordinal: 62000
workflow_history:
  - at: '2026-12-29T23:02:05Z'
    status: To Do
  - at: '2026-12-29T23:04:24Z'
    from: To Do
    status: In Progress
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Homebrew renamed the `cursor` cask to `grok-build-app`. The current cask installs `Grok Build.app` in place of `Cursor.app`, so this is a product choice and not only a token rename. The owner picks one: rename the entry, remove it, or keep it as is.

### Evidence (2026-12-29)

- Refresh log: `cursor was renamed to grok-build-app`. Installed: `/Applications/Cursor.app` 3.20.21 (self-updated). Cask: 3.36.19, `Grok Build.app`.
- `brew bundle check` on a one-line Brewfile, with and without `HOMEBREW_NO_UPGRADE_AUTO_UPDATES_CASKS=1` (set by install.sh):
  - `cask "cursor"`: satisfied in both cases, with the rename warning.
  - `cask "grok-build-app"`: satisfied with the variable set; `needs to be installed or updated` without it.
- So a rename does not change `make refresh`, but a bare `brew bundle` would then replace Cursor with Grok Build. A bare `brew upgrade` already lists `grok-build-app` as outdated under either name.
- A new Mac gets `Grok Build.app` under either name.

### Scope

- The `cask "cursor"` line in `Brewfile`, and the list of unguarded CLI casks in the manage-packages `managers.md` reference (plus its generated mirrors) if the token changes.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 The owner decision (rename, remove, or keep) is recorded in this ticket
- [ ] #2 Brewfile and the managers.md cask list match that decision
- [ ] #3 make refresh leaves /Applications/Cursor.app in place
<!-- AC:END -->
