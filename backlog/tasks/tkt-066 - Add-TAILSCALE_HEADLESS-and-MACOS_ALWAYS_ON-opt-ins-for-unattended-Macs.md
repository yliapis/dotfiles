---
id: TKT-066
title: Add TAILSCALE_HEADLESS and MACOS_ALWAYS_ON opt-ins for unattended Macs
status: Done
assignee: []
created_date: '2026-12-30T00:16:06Z'
updated_date: '2026-12-30T01:37:32Z'
field_updated_at:
  status: '2026-12-30T01:37:32.798Z'
  labels: '2026-12-30T00:33:27.684Z'
  content: '2026-12-30T01:37:32.720Z'
labels:
  - install
  - estimate:L
dependencies: []
references:
  - install.sh
  - Brewfile
  - scripts/install-tailscale.sh
  - README.md
  - ai-coding/plugins/dotfiles-dev/skills/manage-packages/references/managers.md
  - https://tailscale.com/kb/1065/macos-variants
  - https://github.com/tailscale/tailscale/wiki/Tailscaled-on-macOS
modified_files:
  - install.sh
  - Brewfile
  - scripts/install-tailscale.sh
  - README.md
  - ai-coding/plugins/dotfiles-dev/skills/manage-packages/references/managers.md
priority: medium
type: feat
ordinal: 63000
workflow_history:
  - at: '2026-12-30T00:16:07Z'
    status: To Do
  - at: '2026-12-30T00:40:01Z'
    from: To Do
    status: In Progress
    checked: {ac: [1, 5, 16]}
  - at: '2026-12-30T01:37:32Z'
    checked: {ac: [5]}
  - at: '2026-12-30T01:37:32Z'
    from: In Progress
    status: Done
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
An unattended Mac should be reachable over Tailscale after a reboot, before anyone logs in. The Tailscale app cannot do that; the open-source `tailscaled` daemon can. Add a macOS-only opt-in, `TAILSCALE_HEADLESS=1`, that sets up the daemon instead of the app. Add a second, independent opt-in, `MACOS_ALWAYS_ON=1`, for the power settings such a Mac usually needs. Both are off by default.

### Decisions (user, 2026-12-29)

- Names: `TAILSCALE_HEADLESS` for Tailscale, `MACOS_ALWAYS_ON` for power.
- If the Tailscale app is present, the script uninstalls it. This supersedes the original decision to stop and print the removal steps and never uninstall the app from the script. Printing steps was self-defeating: the refusal kept `HOMEBREW_TAILSCALE_HEADLESS` unset, so the Brewfile went on installing the very cask the check had refused over. The original concern stands and is handled instead by a terminal guard, because the uninstall needs `sudo` and cuts this Mac off Tailscale until the daemon signs in: an unattended run with no terminal refuses and changes nothing, and the docs say to run it at the Mac or on its local network.
- The Brewfile also reads an installed `tailscale` formula as a headless marker, so the app stays off while the switch is unfinished. Uninstalling the formula is the documented way back to the app.
- The script runs `sudo tailscale up` itself and waits for the sign-in. No auth key support.
- Later refreshes detect the installed daemon, so `TAILSCALE_HEADLESS=1` is needed only once per Mac.
- Install the daemon with Tailscale's own `tailscaled install-system-daemon` and add restart-after-crash to its launchd file. Do not use `sudo brew services`.
- When a refresh upgrades the formula, update and restart the running daemon automatically.
- The target is a separate, always-on Mac, not the MacBook this ticket was written on.
- `TAILSCALE_HEADLESS=1` turns FileVault off automatically if it is on. A separate variable and a y/N prompt were both offered and declined.

### Intended behavior

`TAILSCALE_HEADLESS=1`:

1. Check for the app before `brew bundle` runs. If it is there, report that it will be uninstalled; with no terminal, refuse and change nothing.
2. Install the `tailscale` formula instead of the `tailscale-app` cask, and treat that installed formula as a marker so later runs do not put the cask back.
3. Uninstall the app, after the formula check so a missing formula never leaves the Mac with neither: `brew uninstall --cask tailscale-app` where brew owns it, otherwise quit the app, delete it and `pkgutil --forget` its receipt. The app's network extension outlives the app until a reboot, so when it is still running the script stops and asks for a reboot and a re-run.
4. `sudo tailscaled install-system-daemon`, then set `KeepAlive` in its launchd file and reload it.
5. `sudo tailscale up`, then remind the user to disable key expiry for this Mac in the admin console.
6. If FileVault is on, say that disk encryption is being turned off and run `sudo fdesetup disable`.

`MACOS_ALWAYS_ON=1`: `sudo pmset -a sleep 0` and, where supported, `sudo pmset -a autorestart 1`.

### Evidence (main @ 9a70aa4, 2026-12-29)

- `Brewfile:207` installs `cask "tailscale-app"` on every Mac, so a refresh would put the app back next to the daemon unless the Brewfile line is gated too.
- Homebrew strips ordinary env vars before it evaluates a Brewfile. In a test Brewfile, `ENV["TAILSCALE_DAEMON"]` was not visible and `ENV["HOMEBREW_TAILSCALE_DAEMON"]` was. `install.sh` must therefore pass the choice under a `HOMEBREW_` name, or the Brewfile must detect the installed daemon itself.
- `sudo brew services` was rejected (Homebrew 7.0.24 source, not run). It takes root ownership of the formula's opt, keg and bin paths, so an upgrade warns and leaves the old version on disk. `brew upgrade` does not restart the daemon. Root would also run a file under `/opt/homebrew`, which the user's account can replace.
- `tailscaled install-system-daemon` (v1.106.7 source, not run) copies the binary to `/usr/local/bin/tailscaled` and writes `/Library/LaunchDaemons/com.tailscale.tailscaled.plist`. That file has `RunAtLoad` but no `KeepAlive`, and each run rewrites it. `plutil -replace KeepAlive -bool true` worked on a scratch copy; `-insert` fails if the key already exists.
- A scratch Brewfile that checks `HOMEBREW_TAILSCALE_HEADLESS` or the launchd file selected `tailscale-app` by default, and `tailscale` in the other two cases.
- `scripts/install-tailscale.sh` exits early on macOS and is the natural home for the daemon steps. Its `command -v tailscale` check also matches the app's CLI wrapper at `/usr/local/bin/tailscale`.
- `managers.md:142-144` says not to add `brew "tailscale"`; that rule needs this exception.
- `print_usage` prints fixed header lines (`sed -n '4,30p'`), so new header lines shift what `--help` shows.
- `pmset -g cap` on the current MacBook does not list `autorestart`.
- `fdesetup isactive` exits 0 when FileVault is on, 1 when off and 2 when on but busy (man page). `fdesetup disable` has no option to supply credentials: it asks for them, so it needs a terminal. Decryption continues in the background after it returns (Addigy support article, not run here).

### Review findings (2026-12-29)

- `install-system-daemon` removes the old daemon before it copies the new one. This Mac will often be refreshed over Tailscale, so the swap must survive a dropped session and restore the old version if the new one does not reconnect.
- A Mac with both the app and the daemon must deal with the app first, before any daemon or FileVault step.
- A daemon started earlier with `sudo brew services start tailscale` would run next to the new one.
- `TAILSCALE_HEADLESS` leaves sleep settings alone, and a sleeping Mac may be unreachable.
- Homebrew has no prebuilt `tailscale` for Intel Macs, and `install.sh` assumes the Apple silicon prefix.
- An isolated run of `tailscaled` 1.106.7 reported `NeedsLogin` when signed out. Its source lets any local user read the status without `sudo`.
- Removing the app leaves its network extension running until a reboot, and the refusal that causes is what reinstated the cask on the next refresh until the Brewfile learned the formula marker.

### Limits to document

- `TAILSCALE_HEADLESS=1` turns off disk encryption, so anyone who takes the Mac can read its disk. Say this wherever the variable is documented.
- While FileVault is on, the daemon cannot start after a cold boot until someone unlocks the disk.
- A device management profile that enforces FileVault can block turning it off.
- `tailscaled` has no menu bar app and no auto-updates, and the Mac can advertise as an exit node but cannot use one.
- MagicDNS names do not resolve from the Mac until `100.100.100.100` is set as its DNS server by hand.
- Tailscale recommends this variant only for unattended installs managed by experienced administrators.

### Related

- TKT-029: bootstrap ignores failures from `scripts/install-*.sh`. This ticket wraps that one call in `run_step`, because a failed daemon or FileVault step must not end in "install complete". The rest of TKT-029 stays open.
- TKT-028: `CLEAR_CACHE=1` uninstalls anything the Brewfile does not select, which must not include the daemon's formula.

### Out of scope

- Linux, which already runs `tailscaled` as a system service through the official installer.
- Changing DNS, Remote Login or auto-login.
- Turning FileVault back on. The docs say how to do it by hand.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 With neither variable set, on a Mac without the daemon, the Brewfile still selects the tailscale-app cask and no Tailscale daemon or power setting changes
- [ ] #2 TAILSCALE_HEADLESS=1 on a Mac without the app installs the tailscale formula, not the cask, and leaves tailscaled running as a root LaunchDaemon from the root-owned /usr/local/bin/tailscaled
- [ ] #3 launchd restarts tailscaled after the process is killed, both after the first install and after an update
- [ ] #4 After a reboot with nobody logged in and FileVault fully off, tailscale ping from another device reaches the Mac
- [x] #5 TAILSCALE_HEADLESS=1 with the Tailscale app present uninstalls the app and its cask and pkg receipts, does so only after the tailscale formula is in place, refuses and changes nothing when there is no terminal, and reports the step as failed while the app's network extension is still running
- [ ] #6 The script runs sudo tailscale up when signed out, stops waiting after a time limit, skips it when already signed in, and prints the command instead of waiting when there is no terminal
- [ ] #7 After sign-in the script prints reminders to disable key expiry, remove the Mac's old device entry, and turn on Remote Login or Screen Sharing
- [ ] #8 A later make refresh or bare brew bundle without the variable on a headless Mac does not install the app and leaves the daemon running, and the brew bundle cleanup preview does not list tailscale
- [ ] #9 A make refresh that upgrades the tailscale formula updates and restarts the daemon and confirms that it reconnected; with no terminal it prints the commands and reports the step as failed
- [ ] #10 A refresh that does not change the Tailscale version neither restarts the daemon nor asks for a sudo password for it
- [ ] #11 TAILSCALE_HEADLESS=1 with FileVault on, once the daemon is running and signed in, says that disk encryption is being turned off, runs sudo fdesetup disable, and confirms that fdesetup status reports off or decrypting
- [ ] #12 If FileVault cannot be turned off, or there is no terminal, the script prints the command and reports the step as failed in both install and refresh modes; if it is already off or decrypting, the script does not run fdesetup disable
- [ ] #13 Without TAILSCALE_HEADLESS=1 the script never changes FileVault; on a Mac with the daemon and FileVault on, it only warns
- [ ] #14 MACOS_ALWAYS_ON=1 works without TAILSCALE_HEADLESS, sets pmset sleep 0 and autorestart 1, does not call sudo when they are already set, and skips autorestart with a message where pmset -g cap does not list it
- [ ] #15 On Linux both variables change nothing and scripts/install-tailscale.sh behaves as before
- [x] #16 The install.sh header, --help, README and managers.md document both variables, state that TAILSCALE_HEADLESS turns off disk encryption, cover the limits above, how to go back to the app and how to undo the power settings, and make mirrors-check passes
- [ ] #17 An update started from a session that then disconnects still finishes, and if the new daemon does not reconnect the previous version is restored and running
- [ ] #18 TAILSCALE_HEADLESS=1 changes nothing and explains why on an Intel Mac, while the app's extension is still running, or when a sudo brew services Tailscale daemon exists
- [ ] #19 TAILSCALE_HEADLESS=1 warns when the Mac can still go to sleep and names MACOS_ALWAYS_ON
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
1. **Brewfile.** Replace the `tailscale-app` line with a macOS-only switch: `brew "tailscale"` when `ENV["HOMEBREW_TAILSCALE_HEADLESS"] == "1"` or `/Library/LaunchDaemons/com.tailscale.tailscaled.plist` exists, otherwise `cask "tailscale-app"`. `brew bundle cleanup` reads the same file, so it follows the same choice.
2. **Checks before anything changes.** `scripts/install-tailscale.sh --check` refuses to continue on an Intel Mac, when the app or its Homebrew receipt is present, when the app's extension is still running (reboot needed), or when a `sudo brew services` daemon exists. Each refusal prints what to do. `install.sh` runs it through `run_step` before `brew bundle` in both modes. On success it exports `HOMEBREW_TAILSCALE_HEADLESS=1`; on refusal it sets `TAILSCALE_HEADLESS=0` for the rest of the run.
3. **Daemon.** The macOS branch of `scripts/install-tailscale.sh` runs when `TAILSCALE_HEADLESS=1` or the launchd file exists, and repeats the checks first, so a Mac with both the app and the daemon never gets further.
   - Compare the installed binary with the formula's using `cmp`. If they match, do not call `sudo`.
   - Otherwise start one root process in the background, detached from the terminal: back up the old binary, run `install-system-daemon`, set `KeepAlive`, reload, and wait for Tailscale to answer. If it was connected before and does not reconnect, reinstall the backup. If a first install fails, uninstall it. Log to `/var/log`; the script waits for the result.
4. **Sign-in.** Read `BackendState` from `tailscale status --json`. If signed out, run `sudo tailscale up` with a time limit, then print the reminders: disable key expiry, remove the Mac's old device entry, and turn on Remote Login or Screen Sharing.
5. **FileVault.** Last, only when `TAILSCALE_HEADLESS=1` is set for this run and Tailscale is connected. Use `fdesetup isactive` and `fdesetup status`; do not wait for decryption. If only the daemon was detected, warn and change nothing.
6. **Sleep warning.** With `TAILSCALE_HEADLESS=1`, warn if the Mac can still go to sleep and name `MACOS_ALWAYS_ON`.
7. **MACOS_ALWAYS_ON.** An `install.sh` function run through `run_step` in both modes. It calls `sudo pmset` only for values that need to change, and sets `autorestart` only where `pmset -g cap` lists it.
8. **Failures in bootstrap.** Run `run_install_scripts` through `run_step` in `do_bootstrap`, as `do_refresh` already does.
9. **Docs.** `install.sh` header and `--help`, README and `managers.md`, then `make mirrors`. Say next to `TAILSCALE_HEADLESS` that it turns off disk encryption. Cover the way back to the app, undoing the power settings, and that a manual `brew upgrade` leaves the old daemon running until the next refresh.
10. **Verify.**
    - On the MacBook: default behavior, the app-present stop (FileVault must still be on afterwards), the daemon, sign-in, FileVault and power paths against stand-in commands, and `make mirrors-check`.
    - On the always-on Mac: install, sign-in, FileVault turning off, crash restart, a refresh without the variable, an upgrade over a Tailscale SSH session, and `tailscale ping` from another device after a reboot with nobody logged in. Wait until `fdesetup status` says FileVault is off before the reboot test.
    - On Linux: both variables change nothing.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Implemented 2026-12-29 on the MacBook (macOS 26.6.2, Apple silicon, Tailscale app installed, FileVault on). Not yet run on the always-on Mac, so this stays In Progress.

**Proven on the real system**

- AC1: `brew bundle list` on the repo Brewfile selects `tailscale-app`; `brew bundle check` exits 0; the script skips.
- AC5: `TAILSCALE_HEADLESS=1 ./scripts/install-tailscale.sh` in a terminal printed the removal steps and exited 1. FileVault stayed on, Tailscale stayed `Running`, and no formula or daemon was installed.
- AC16: header, `--help`, README and `managers.md` updated; `make mirrors-check` passes.
- Part of AC3: with real launchd, a user-session test job using Tailscale's launchd file plus `KeepAlive` came back 9 seconds after `kill -9`.

**Passed only with stand-in commands** (`sudo`, `launchctl`, `fdesetup`, `pmset`, `tailscale`, `tailscaled`, `brew`)

- AC6, AC7: sign-in, reminders, a failed sign-in, and no terminal.
- AC8, AC10: a refresh without the variable keeps the daemon and calls no `sudo`.
- AC9, AC17: upgrade; rollback when the new version never answers; the upgrade finishes after the terminal is closed halfway through.
- AC11, AC12, AC13: FileVault turned off, refused, busy, already decrypting, and warning only. `make install` mode also exits 1 when it fails.
- AC14, AC19: laptop and desktop power settings, no `sudo` when already set, and the sleep warning.
- AC15: on simulated Linux, the old and new script give identical output.
- AC18: Intel, extension still running, and existing Homebrew service.

**To do on the always-on Mac** (at the Mac or on its local network)

1. `make refresh TAILSCALE_HEADLESS=1 MACOS_ALWAYS_ON=1`, following the app removal steps if it stops.
2. `sudo launchctl print system/com.tailscale.tailscaled` shows it running; `sudo pkill -9 tailscaled`, then `tailscale status` works again within a minute.
3. `make refresh` without the variables: no app, no Tailscale `sudo` prompt.
4. When `fdesetup status` says only "FileVault is Off.", reboot, do not log in, and run `tailscale ping <mac-name>` from another device.
5. After the next Tailscale release, run `make refresh` over SSH through Tailscale.

### Update 2026-12-29 (main @ ca251c0)

The app-present behavior changed from "stop and print the removal steps" to
"uninstall the app". The refusal was self-defeating: it kept
`HOMEBREW_TAILSCALE_HEADLESS` unset, so `brew bundle` reinstalled the very cask
the check had refused over. The Brewfile now also reads an installed
`tailscale` formula as a headless marker, so the app stays off while the switch
is unfinished.

**Proven on this MacBook** (macOS 26.6.2, Apple silicon)

- AC5: `make refresh TAILSCALE_HEADLESS=1` uninstalled the app. `/Applications/Tailscale.app`, `/opt/homebrew/Caskroom/tailscale-app` and the `com.tailscale.ipn.macsys` pkg receipt are all gone, and the `tailscale` formula is installed. With no terminal, `./scripts/install-tailscale.sh --check` refused and changed nothing. With the app's network extension still running, the run printed the reboot instruction, reported `dotfiles refresh finished with failures: TAILSCALE_HEADLESS check`, and `make` exited 1.
- Part of AC8: three later refreshes ran `brew bundle` without the variable and did not reinstall the cask. Before the Brewfile marker existed, an earlier run did reinstall it and prompted for a sudo password. "Leaves the daemon running" and the `brew bundle cleanup` preview are still unproven.
- AC16: `managers.md` now documents the third Brewfile condition and the uninstall; `make mirrors` regenerated the four mirrors and `make mirrors-check` passes.

**Still unproven at close.** AC2, AC3, AC4, AC6, AC7, AC9 to AC15, AC17, AC18
and AC19 stand as they did before: stand-in commands only, or not run at all.
The always-on Mac was never set up, and this MacBook has not been rebooted, so
`tailscaled` has never been installed or signed in here and FileVault is
untouched. Closed as Done at the user's request with those criteria left
unchecked rather than asserted.
<!-- SECTION:NOTES:END -->
