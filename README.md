# dotfiles

run installation with the following command:

```sh
source install.sh
```

Refresh mode (brew upgrades, re-run `install-*.sh`):

```sh
./install.sh --refresh
# or: make refresh
```

Coding-tools sync is off unless `SYNC_CODING_TOOLS` is `1`.
`make install` and `make refresh` set `SYNC_CODING_TOOLS=1`.
A direct `./install.sh` run does not.

If you want to skip the sync:

```sh
make refresh SYNC_CODING_TOOLS=0
```

The sync writes under `$HOME` unless you set `SYNC_CODING_TOOLS_DEST`.

```sh
make sync SYNC_CODING_TOOLS_DEST=/tmp/coding-tools
```

## Unattended Mac

Two opt-ins set up a Mac that you reach remotely. Both are off by default and
do nothing on Linux.

```sh
make install TAILSCALE_HEADLESS=1 MACOS_ALWAYS_ON=1
# or, on a Mac that is already set up:
make refresh TAILSCALE_HEADLESS=1 MACOS_ALWAYS_ON=1
```

Each step also has its own target, for when you do not need a full refresh:

```sh
make tailscale-headless   # TAILSCALE_HEADLESS=1 alone; TURNS OFF FILEVAULT
make always-on            # MACOS_ALWAYS_ON=1 alone
make remote-login         # SSH, see below
make headless-check       # read-only: is this Mac ready to leave alone?
```

`make tailscale-headless` needs the `tailscale` formula. If it is missing, the
script changes nothing and prints the refresh command that installs it.
`make headless-check` names a fix for each problem and fails if there are any.

**`TAILSCALE_HEADLESS=1` turns off FileVault (disk encryption).** Anyone who
takes the Mac can then read its disk. With FileVault on, the Mac is unreachable
after a power cut until someone unlocks it in person.

It also replaces the Tailscale app with the open-source `tailscaled`, which
starts at boot, before anyone logs in. It needs Apple silicon and a terminal,
because it asks for your password and a Tailscale sign-in. You set it once:
later refreshes detect the daemon, keep it updated, and leave FileVault alone.

If the Tailscale app is installed, the script uninstalls it first, because the
two cannot run together. Do this at the Mac or on its local network, because it
drops the Tailscale connection. The app's network extension usually outlives
the app; when it does, the script asks you to reboot and run it again. Once
the `tailscale` formula is installed, the Brewfile stops offering the app, so a
refresh between those two steps cannot put it back. An unattended run with no
terminal removes nothing and says so.

`tailscaled` has some limits:

- There is no menu bar app and it does not update itself. After a manual
  `brew upgrade`, the old version keeps running until the next `make refresh`.
- The Mac can be an exit node but cannot use one.
- Tailscale names do not resolve on the Mac until you set `100.100.100.100` as
  its DNS server.
- Tailscale recommends it only for unattended Macs run by experienced admins.

To go back to the app:

```sh
sudo tailscaled uninstall-system-daemon
brew uninstall --formula tailscale
make refresh
```

Uninstalling the formula is the step that lets the Brewfile offer the app
again; `make refresh` then installs it.

Then turn FileVault back on in System Settings > Privacy & Security.

`MACOS_ALWAYS_ON=1` stops the Mac going to sleep when idle and, where supported,
restarts it after a power cut. To undo it, run `sudo pmset -a sleep 1` and
`sudo pmset -a autorestart 0`.

### SSH access

`scripts/remote-login.sh` turns macOS's own SSH server (Remote Login) on or off.
You run it by hand; `make install` and `make refresh` never touch SSH.

```sh
make remote-login          # on, now and after every reboot
make remote-login-status
make remote-login-off
```

Turning it on or off needs a terminal, because it asks for your password.
Inside an SSH session, `make remote-login-off` refuses; run
`scripts/remote-login.sh off --force` to do it anyway. In scripts, use
`scripts/remote-login.sh status`, which exits 0 only if SSH is on and survives a
reboot.

- SSH listens on every network the Mac joins, not only Tailscale, and accepts
  account passwords by default. Use a strong one.
- With FileVault on, SSH is unreachable after a cold boot until someone unlocks
  the disk.

Linux is not supported yet: the script says so and changes nothing.

### Local name

`scripts/local-dns.sh` sets the `name.local` that other devices on the same
network use to reach this Mac. You run it by hand; `make install` and
`make refresh` never rename the Mac.

```sh
make local-dns HOSTNAME=mybox   # this Mac becomes mybox.local
make local-dns REVERT=1         # restore the original name
make local-dns                  # show the name; change nothing
```

Changing the name needs a terminal, because it asks for your password. The
script stops if another device already answers to the new name. `REVERT=1`
restores the name from before the first change, however many times you changed
it since.

- The old `.local` name stops working, so update SSH configs and bookmarks that
  use it.
- The name in your shell prompt and the name your router gives out are separate,
  and the script does not set them.

Linux is not supported yet: the script says so and changes nothing.

### Pi-hole

`scripts/pi-hole.sh` runs [Pi-hole](https://pi-hole.net), a DNS server that
blocks ads, on this Mac. You run it by hand; `make install` and `make refresh`
never start it.

```sh
make pi-hole                  # install or update; starts at boot
make pi-hole PIHOLE_BOOT=0    # the same, but not at boot
make pi-hole-status
make pi-hole-uninstall        # saves a settings backup first
```

Pi-hole needs Linux, so its official container runs in a small
[Lima](https://lima-vm.io) VM (2 CPUs, 1 GB of memory). The script installs Lima
if it is missing. Starting at boot needs a terminal, because it asks for your
password.

DNS is on port 53 and the web page is at `http://<name>.local:8053/admin`. Set
its password after the first install:

```sh
limactl shell pihole sudo docker exec -it pihole pihole setpassword
```

No device uses Pi-hole until you point its DNS at this Mac. For Tailscale
devices, add this Mac's Tailscale IP as a nameserver in the admin console.

- Every device that uses it loses name lookups while this Mac is off.
- Pi-hole sees all devices as one client, because the VM hides their addresses.
- It answers on IPv6 too. If this Mac has a public IPv6 address, make sure your
  router blocks incoming connections.
- With FileVault on, it does not start after a cold boot until someone unlocks
  the disk.

### Glances

`scripts/glances-web.sh` serves [Glances](https://github.com/nicolargo/glances),
a system monitor, as a web page on your home network. It starts at boot, before
anyone logs in. You run it by hand; `make install` and `make refresh` never
start it.

On a new Mac, after `make install`:

```sh
make glances-web-password     # choose the web password
make glances-web              # install or update; starts at boot
```

Then open `http://<name>.local/glances` from another device and log in as
`glances`. The other targets:

```sh
make glances-web-status
make glances-web-restart      # after an upgrade of glances
make glances-web-uninstall    # keeps the password hash
```

Installing needs a terminal, because it asks for your password. Run
`make glances-web` again after you change the web password, the Mac's name, or a
setting. The settings are at the top of the script:

| Setting | Purpose |
| --- | --- |
| `PORT` | `80`, so the address needs no port number |
| `URL_PREFIX` | `/glances`; the rest of the site returns 404 |
| `EXTRA_HOSTS` | Other names or IPs to answer to, such as a Tailscale name |
| `KEEP_AWAKE` | `1` stops idle sleep on AC power; `make always-on` does this for the whole Mac |

- Glances runs as your user, not root.
- The password hash and the generated config stay in
  `~/Library/Application Support/glances-web/`, outside this repo.
- The page uses HTTP, so your home network carries the password unencrypted. Do
  not reuse a password from anywhere else.
- It refuses any name it does not know, including the Mac's IP address and
  Tailscale name.
- With FileVault on, it does not start after a cold boot until someone unlocks
  the disk.

## Makefile

Common tasks are wrapped in a `Makefile`. List all targets with:

```sh
make help
```

## Project mirrors

`.cursor/`, `.claude/`, and `.opencode/` each carry flattened `commands/`,
`skills/`, and `agents/` mirrors of
`ai-coding/plugins/*/{commands,skills,agents}`. `.agents/skills/` is the
cross-platform skill tree those tools and Codex read when this repository is
the workspace.
`.pi/prompts/` holds the commands as [pi](https://pi.dev) prompt templates; pi
reads its skills from `.agents/skills/` and has no subagents. pi drops command
arguments when a template has no placeholder, so the generator appends a
`$ARGUMENTS` section to commands that lack one.
`ai-coding/plugins/` is the only place to edit; every mirror is generated by
[`scripts/sync-project-mirrors.sh`](scripts/sync-project-mirrors.sh):

`.agents/skills/` is the official Codex and cross-platform Agent Skills root
(repo skills here; user skills in `$HOME/.agents/skills`).
`$CODEX_HOME/skills` is a deprecated compatibility location and is not
generated. Codex loads those skills without a plugin install. Plugin packaging
is per-plugin `.codex-plugin/plugin.json` plus
`.agents/plugins/marketplace.json`. `make sync-agents` copies that catalog
to `~/.agents/plugins/marketplaces/yliapis-dotfiles`. There is no root
`.codex-plugin/` folder.

```sh
make mirrors        # regenerate, pruning entries whose source is gone
make mirrors-check  # no-write drift check; non-zero when a mirror is stale
```

The same script generates one extra mirror, `.claude/hooks/` from
[`ai-coding/hooks/`](ai-coding/hooks) — see Cloud Agents below.

## Cloud Agents

Cloud coding agents boot via the provider-agnostic
[`ai-coding/hooks/cloud-agent-bootstrap.sh`](ai-coding/hooks/cloud-agent-bootstrap.sh),
which installs prerequisites so necessary commands for development are runnable
on a fresh VM. Two providers are wired up today, and both run that one script:

| Provider | Entry point | Path it invokes |
| --- | --- | --- |
| Cursor | [`.cursor/environment.json`](.cursor/environment.json) `install` | `ai-coding/hooks/cloud-agent-bootstrap.sh` |
| Claude Code | [`.claude/settings.json`](.claude/settings.json) `SessionStart` hook | `.claude/hooks/session-start.sh` |

Claude Code discovers hooks by path inside `.claude/`, so
[`ai-coding/hooks/session-start.sh`](ai-coding/hooks/session-start.sh) — a thin
adapter that execs the bootstrap — is mirrored there by `make mirrors` along
with the bootstrap it calls. Cursor's `install` takes an arbitrary path and
reads `ai-coding/hooks/` directly, so it needs no mirror. Edit
`ai-coding/hooks/` and regenerate; `make mirrors-check` fails on a stale
`.claude/hooks/`.

The hook is a no-op unless `CLAUDE_CODE_REMOTE=true`, so local Claude Code
sessions on an already-provisioned machine skip it and leave `./install.sh` in
charge. The Claude Code hook runs synchronously: sessions start slightly slower,
but no task can race a half-installed VM.
