# dotfiles

Shell configuration, packages, and AI coding tools for macOS and Linux.

## Repo architecture

[`diagrams/repo-structure.md`](diagrams/repo-structure.md) shows the main parts of this repo and where each one goes.

## Install

```sh
./install.sh        # install
make install        # install, and also sync the AI coding tools
make refresh        # upgrade an existing installation, and also sync
make help           # list all targets
```

The header of `install.sh` lists the options. For example, `make refresh SYNC_CODING_TOOLS=0` skips the sync, and `INSTALL_PI=0` skips the [pi](https://pi.dev) coding agent.

Rust is not installed by default. To install or update it with [rustup](https://rustup.rs), run `make refresh INSTALL_RUST=1`. To remove it, run `make refresh UNINSTALL_RUST=1`. This command deletes `~/.cargo` and `~/.rustup`, and also the programs that you installed with `cargo install`. If you set both options, Rust is removed.

The installation overwrites `~/.vimrc`, `~/.tmux.conf`, `~/.shell_extras.sh`, and `~/.cursor/mcp.json`. To keep your old files, run `make install BACKUP_OLD_DOTFILES=1`. This command first copies the files that differ to `~/.dotfiles-backup-<UTC-timestamp>/`. `make unlink` does not remove or restore these files.

## Mac GUI settings

`make bootstrap-mac-gui` sets the scroll direction, the Dock, and dark mode. `make install` and `make refresh` do not run it. On a new Mac, run `make install` first, because the Dock gets only the apps that are installed.

The settings and the list of Dock apps are in `scripts/bootstrap-mac-gui.sh`. The script replaces the Dock. It first saves the old Dock in `~/.local/state/dotfiles/`, and shows the command that restores it.

- Before you run it, quit System Settings.
- If macOS asks, let your terminal control System Events. Dark mode needs this permission.
- If the scroll direction does not change, log out and log in again.

## Mac as a server

These targets are only for macOS. `make install` and `make refresh` do not run them by default.

| Target | Result |
| --- | --- |
| `make headless-check` | Shows if the Mac is ready to run unattended. Changes nothing. |
| `make always-on` | The Mac does not sleep when idle, and restarts after a power cut. |
| `make tailscale-headless` | Tailscale starts at boot, without the app. **Turns off FileVault.** |
| `make remote-login` | The SSH server is on, also after a reboot. |
| `make local-dns HOSTNAME=mybox` | The Mac becomes `mybox.local`. `REVERT=1` restores the original name. |
| `make pi-hole` | [Pi-hole](https://pi-hole.net) blocks ads for devices that use this Mac as their DNS server. |
| `make glances-web` | [Glances](https://github.com/nicolargo/glances) shows system load at `http://<name>.local/glances`. |

If FileVault is on, none of these services start after a cold boot until someone unlocks the disk.

To undo `make always-on`, run `sudo pmset -a sleep 1` and `sudo pmset -a autorestart 0`.

### Tailscale

> [!CAUTION]
> If the Mac needs disk encryption, do not continue. This procedure turns off FileVault. Anyone who takes the Mac can then read its disk.

This procedure replaces the Tailscale app with the open-source `tailscaled`. It needs Apple silicon.

1. Use the Mac directly or through its local network, because the Tailscale connection drops.
2. Run `make refresh TAILSCALE_HEADLESS=1`. This command also installs the `tailscale` formula.
3. If the script tells you to reboot, reboot the Mac and run the command again.

`tailscaled` has these limits:

- It does not update itself. After a manual `brew upgrade`, the old version runs until the next `make refresh`.
- The Mac can be an exit node, but it cannot use one.
- Tailscale names do not resolve on the Mac until you set its DNS server to `100.100.100.100`.
- Tailscale recommends it only for unattended Macs with experienced administrators.

To go back to the app, run these commands. Then turn on FileVault in System Settings > Privacy & Security.

```sh
sudo tailscaled uninstall-system-daemon
brew uninstall --formula tailscale
make refresh
```

### SSH

SSH listens on every network that the Mac joins, and accepts account passwords by default. Use a strong password.

### Pi-hole

The first installation shows the command that sets the web password. The web page is at `http://<name>.local:8053/admin`.

Set the DNS server of each device to this Mac. For Tailscale devices, add the Tailscale IP of this Mac as a nameserver in the admin console.

- While this Mac is off, these devices cannot look up names.
- Pi-hole sees all devices as one client.
- Pi-hole also answers on IPv6. If the Mac has a public IPv6 address, make sure that your router blocks incoming connections.

### Glances

1. Run `make glances-web-password`. Use a new password, because HTTP sends it without encryption.
2. Run `make glances-web`.
3. Open the page and log in as `glances`.

The settings are at the top of `scripts/glances-web.sh`. Glances refuses IP addresses and Tailscale names that are not in `EXTRA_HOSTS`. If you change the password, a setting, or the name of the Mac, run `make glances-web` again.

## AI coding tools

`ai-coding/plugins/` contains the commands, skills, and agents. Edit them only there, because all other copies are generated.

```sh
make mirrors        # update the copies in this repo (.agents, .claude, .cursor, .opencode, .pi)
make mirrors-check  # fail if a copy is out of date
make sync           # copy them to your home directory
```

At boot, cloud agents run [`ai-coding/hooks/cloud-agent-bootstrap.sh`](ai-coding/hooks/cloud-agent-bootstrap.sh) to install the necessary tools.

[`AGENTS.md`](AGENTS.md) gives the details of the mirrors and the cloud agents.
