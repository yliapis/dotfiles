---
id: TKT-068
title: >-
  Add make targets for unattended Macs: headless-check, always-on,
  tailscale-headless
status: Done
assignee: []
created_date: '2026-12-30T14:43:01Z'
updated_date: '2026-12-30T14:44:44Z'
field_updated_at:
  status: '2026-12-30T14:44:44.518Z'
  content: '2026-12-30T14:44:44.518Z'
labels:
  - scripts
  - macos
  - estimate:S
dependencies: []
references:
  - install.sh
  - Makefile
  - scripts/install-tailscale.sh
  - README.md
modified_files:
  - scripts/headless-check.sh
  - scripts/macos-always-on.sh
  - install.sh
  - Makefile
  - README.md
priority: medium
type: feat
ordinal: 65000
workflow_history:
  - at: '2026-12-30T14:43:02Z'
    status: In Progress
  - at: '2026-12-30T14:44:44Z'
    from: In Progress
    status: Done
    checked: {ac: [1, 2, 3, 4, 5, 6]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Setting up an unattended Mac takes a full `make refresh` with variables, and nothing reports whether the Mac is ready to leave alone. Add three make targets next to `make remote-login` (TKT-067).

### Decisions (user, 2026-12-30)

- Add all three, including `tailscale-headless`. The concern that it turns off disk encryption was raised first; the name and help text must say so.

### Intended behavior

- `make headless-check` is read-only and needs no `sudo`. It reports whether SSH is on, tailscaled is connected and starts at boot, FileVault is off, the Mac cannot go to sleep, and, where supported, it restarts after a power cut. Each failure names its fix.
- `make always-on` applies the `MACOS_ALWAYS_ON=1` power settings alone. The code moves from `install.sh` to `scripts/macos-always-on.sh`, and `install.sh` calls it.
- `make tailscale-headless` runs `scripts/install-tailscale.sh` with `TAILSCALE_HEADLESS=1`. Without the `tailscale` formula, the script already stops and says how to get it.

### Related

- TKT-066 added both variables. TKT-067 added the SSH script and targets.

### Out of scope

- Linux, and any change to what the two variables do.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 headless-check changes nothing, never calls sudo, names a fix for each failed check, and exits 0 only when every check passes
- [x] #2 always-on sets pmset sleep 0 and, where supported, autorestart 1, and does not call sudo for values already set
- [x] #3 MACOS_ALWAYS_ON=1 through install.sh makes the same pmset calls as before the move, and nothing when unset or on Linux
- [x] #4 tailscale-headless passes TAILSCALE_HEADLESS=1 to install-tailscale.sh, and its help text says it turns off FileVault
- [x] #5 On anything but macOS, headless-check and always-on say so, change nothing, and exit non-zero
- [x] #6 README documents the three targets; bash -n under bash 3.2, zsh -n on install.sh, and shellcheck pass
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
### Evidence (2026-12-30, on top of main @ 5baac48)

- `make headless-check` on the real Mac (macOS 27.2.1): Tailscale, FileVault, sleep and power-cut restart passed; SSH failed, correctly, because it is off.
- With stand-in system commands, `headless-check` gave the right result in 12 states, one per failure plus all-good, all-bad and no `autorestart` support, and never called `sudo`.
- The old `install.sh` function, the new one, and `make always-on` made identical `pmset` calls and returned the same result in 7 starting states, including no `autorestart` support and a failed `sudo`. Unset, or on Linux, `install.sh` makes no calls.
- `make tailscale-headless`, run against a stub `install-tailscale.sh`, passed `TAILSCALE_HEADLESS=1`. It was not run for real.
- Both new scripts refuse on Linux (stubbed `uname`) and exit 1.
- `/bin/bash -n`, `zsh -n install.sh`, `shellcheck` and the three `make *-check` drift checks passed.

`make always-on` now also says when a setting was already correct; the old code said nothing.
<!-- SECTION:NOTES:END -->
