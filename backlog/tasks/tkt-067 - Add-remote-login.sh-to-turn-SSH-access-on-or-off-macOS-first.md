---
id: TKT-067
title: Add remote-login.sh to turn SSH access on or off, macOS first
status: In Progress
assignee: []
created_date: '2026-12-30T14:31:27Z'
updated_date: '2026-12-30T14:41:21Z'
field_updated_at:
  status: '2026-12-30T14:35:54.844Z'
  content: '2026-12-30T14:41:21.144Z'
labels:
  - scripts
  - macos
  - estimate:M
dependencies: []
references:
  - scripts/install-tailscale.sh
  - install.sh
  - README.md
modified_files:
  - scripts/remote-login.sh
  - scripts/install-tailscale.sh
  - README.md
  - Makefile
priority: medium
type: feat
ordinal: 64000
workflow_history:
  - at: '2026-12-30T14:31:28Z'
    status: To Do
  - at: '2026-12-30T14:35:54Z'
    from: To Do
    status: In Progress
  - at: '2026-12-30T14:36:53Z'
    checked: {ac: [5, 6, 7, 8, 9, 10, 11, 12]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
An unattended Mac needs SSH turned on before anyone can work on it remotely, and today that is a manual step in System Settings. Add `scripts/remote-login.sh`, a standalone script that turns the machine's SSH server on or off and reports its state. macOS comes first; Linux follows in a later ticket.

### Decisions (user, 2026-12-30)

- A separate script, not a `MACOS_REMOTE_LOGIN` step inside `scripts/install-tailscale.sh`.
- It turns remote login on and off, not only on.
- Cross-platform eventually, macOS only for now.

### Proposed interface (not yet confirmed)

- `scripts/remote-login.sh on|off|status`. No argument, or an unknown one, prints usage and changes nothing.
- No `install.sh` variable. Turning on SSH is a deliberate, one-time action, so `make install` and `make refresh` never do it. The filename must not match `scripts/install-*.sh`, because `run_install_scripts` runs everything that does.
- Platform code sits behind one `uname -s` dispatch, so Linux can be added without changing the commands.

### Intended behavior (macOS)

`status` needs no `sudo`. It exits 0 only when both of these hold, and names the state otherwise:

- `launchctl print system/com.openssh.sshd` succeeds (running now).
- `launchctl print-disabled system` lists `com.openssh.sshd` as `enabled` (stays on after a reboot). Accept the older `=> false` form too.

`on`:

1. If `status` is already on, say so and stop without `sudo`.
2. `sudo launchctl enable system/com.openssh.sshd`
3. `sudo launchctl bootstrap system /System/Library/LaunchDaemons/ssh.plist`, skipped when the service is already loaded, because it errors then.
4. Wait up to 10 seconds for `nc -z -w 2 127.0.0.1 22`. On failure, point to System Settings > General > Sharing.
5. If the group `com.apple.access_ssh` exists and the current user is not in it, warn that SSH will reject them. Do not change the group.

`off`:

1. If it is already off, say so and stop without `sudo`.
2. Inside an SSH session (`SSH_CONNECTION` is set), refuse unless `--force` is given: it can lock the user out.
3. `sudo launchctl disable` first, then `sudo launchctl bootout system/com.openssh.sshd`, so a session that drops at the bootout has already saved the setting.
4. Confirm that port 22 no longer answers.

With no terminal, `on` and `off` print the command to run and exit non-zero, like `scripts/install-tailscale.sh`.

### Evidence (main @ 6fe34f6, macOS 27.2.1, 2026-12-30)

- With Remote Login off, `launchctl print` cannot find the service, port 22 is closed, and `print-disabled` does not list `com.openssh.sshd` at all. A missing entry therefore does not mean enabled: Apple's `ssh.plist` sets `Disabled` to true, so `status` must look for an explicit `enabled`.
- `man systemsetup`: `-setremotelogin` requires Full Disk Access, which `sudo` does not grant. Use `launchctl` instead.
- `/etc/ssh/sshd_config` and `sshd_config.d` do not turn off password login, and `ssh.plist` limits the service to no particular interface.
- `scripts/install-tailscale.sh:236` tells the user to turn on Remote Login by hand after sign-in.
- Not run here, because they need `sudo`: `enable`, `bootstrap`, `disable`, `bootout`, whether the setting survives a reboot, and whether `bootout` ends open SSH sessions.

### Limits to document

- SSH listens on every network interface, not only Tailscale, and accepts account passwords by default.
- With FileVault on, SSH is unreachable after a cold boot until someone unlocks the disk.

### Related

- TKT-066: unattended Mac opt-ins. It left Remote Login out of scope.

### Out of scope

- Linux support. The later ticket has to handle a missing `openssh-server` and the different service names (`ssh` on Debian and Ubuntu, `sshd` elsewhere).
- Screen Sharing and Tailscale SSH.
- Changes to `sshd_config`, SSH keys, the firewall, or the `com.apple.access_ssh` group.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 status reports on, off, or on only until the next reboot, without sudo and without changing anything, and exits 0 only when SSH is on and stays on after a reboot
- [ ] #2 on turns SSH on and confirms that port 22 answers; a second on says it is already on and does not call sudo
- [ ] #3 off turns SSH off, confirms that port 22 no longer answers, and leaves com.openssh.sshd listed as disabled; a second off does not call sudo
- [ ] #4 After on and a reboot with nobody logged in and FileVault off, an SSH login from another device succeeds
- [x] #5 off inside an SSH session refuses and changes nothing unless --force is given
- [x] #6 With no terminal, on and off change nothing, print the command to run, and exit non-zero
- [x] #7 A failed launchctl step or port check exits non-zero and points to System Settings > General > Sharing
- [x] #8 on warns when com.apple.access_ssh exists and the current user is not a member, and does not change the group
- [x] #9 On Linux and any other platform the script says it is not supported yet, changes nothing, and exits non-zero
- [x] #10 make install and make refresh never run the script
- [x] #11 README documents on, off, status and the limits above; the install-tailscale.sh sign-in reminder names the script and leaves out Remote Login when it is already on
- [x] #12 /bin/bash -n (bash 3.2) and shellcheck pass on both scripts
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
1. Add `scripts/remote-login.sh` with `on`, `off [--force]` and `status`, and one `uname -s` dispatch.
2. Point the sign-in reminder in `scripts/install-tailscale.sh` at it, and skip that line when SSH is already on.
3. Document it in the README's Unattended Mac section.
4. Test with stubbed `sudo`, `launchctl`, `nc`, `dseditgroup`, `uname` and `id` against a fake service state. Run `status` and the no-terminal refusals for real.
5. Left for the user, because they need `sudo` and a reboot: a real `on` and `off`, and an SSH login from another device after a reboot.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Implemented as `scripts/remote-login.sh`, run by hand, with no `install.sh` variable.

### Evidence (2026-12-30, on top of main @ fae178a)

- 35 of 35 checks passed with `sudo`, `launchctl`, `nc`, `dseditgroup`, `id` and `uname` stubbed over a fake service state, under macOS's bash 3.2.
- On the real Mac (macOS 27.2.1, SSH off): `status` reported off, `on` without a terminal refused and changed nothing, and `off` reported already off without `sudo`.
- The sign-in reminder, run from a copy with `tailscale` stubbed, named the script when SSH was off and left that line out when it was on.
- `run_install_scripts`, run from `install.sh` against stub scripts, did not run `remote-login.sh`.
- `/bin/bash -n`, `shellcheck`, `make mirrors-check`, `make skills-index-check` and `make commands-index-check` passed.

### Added beyond the description

- `on` and `off` refuse to run as root. `sudo` drops `SSH_CONNECTION`, which would hide an SSH session from the lockout check.
- `status` also reports a fourth state: off now, but on at the next reboot. A failed `on` can leave that behind.

### Still unproven

Criteria 1 to 4 have only stub evidence, or none for 4. They need `sudo` on a real Mac and a reboot:

1. `scripts/remote-login.sh on`, then `status`, then `on` again. The second `on` must not ask for a password.
2. Reboot, do not log in, and SSH in from another device.
3. At the Mac: `scripts/remote-login.sh off`, then `status`, then `off` again.

### Make targets (user request, 2026-12-30)

`make remote-login` turns SSH on, `make remote-login-off` turns it off, and `make remote-login-status` shows the state. The status target always exits 0, so that "SSH is off" does not look like a make error; use the script for its exit code. There is no force target: inside an SSH session the refusal prints the script command instead. All three passed with stubbed system commands under zsh and `/bin/sh`.
<!-- SECTION:NOTES:END -->
