---
id: TKT-064
title: Install memex from homebrew/core and drop nicosuave/tap
status: To Do
assignee: []
created_date: '2026-12-29T23:02:03Z'
labels:
  - brewfile
  - estimate:XS
dependencies: []
references:
  - Brewfile:9
  - Brewfile:169
  - https://formulae.brew.sh/formula/memex
priority: low
type: chore
ordinal: 61000
workflow_history:
  - at: '2026-12-29T23:02:04Z'
    status: To Do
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
- [ ] #1 Brewfile installs memex by its homebrew/core name and has no nicosuave/tap line
- [ ] #2 brew bundle with the repo Brewfile prints no memex rename warning
- [ ] #3 brew bundle cleanup preview no longer lists memex for removal
<!-- AC:END -->
