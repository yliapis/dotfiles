#!/usr/bin/env bash
# install-pi.sh — pi coding agent (https://pi.dev) via the official installer
# (https://pi.dev/install.sh). Idempotent; safe to re-run from install.sh
# (picked up by the scripts/install-*.sh glob), where INSTALL_PI=0 skips it.
#
# The installer puts pi under ~/.pi/agent and links it into ~/.local/bin. A
# re-run updates that install. A pi from somewhere else, such as Homebrew, is
# left alone. The exception is pi's old npm package, @mariozechner/pi-coding-agent:
# it gets no more updates and the installer refuses to run next to it, so it is
# replaced. Settings and sessions in ~/.pi/agent are kept.

set -euo pipefail

OLD_PACKAGE="@mariozechner/pi-coding-agent"
AGENT_DIR="${PI_CODING_AGENT_DIR:-$HOME/.pi/agent}"

if ! command -v npm >/dev/null 2>&1; then
  echo "[install-pi] npm not found on PATH; skipping (install Brewfile first)"
  exit 0
fi

# The installer links pi into ~/.local/bin only if that is on PATH. New shells
# get it from home-config/.shell_extras.sh; a first install has not yet.
if [[ ":$PATH:" != *":$HOME/.local/bin:"* ]]; then
  export PATH="$HOME/.local/bin:$PATH"
fi

old_pi=""
current_pi=$(command -v pi || true)
if [[ -n "$current_pi" && "$(readlink "$current_pi" || true)" == *"/$OLD_PACKAGE/"* ]]; then
  old_pi=$current_pi
elif [ -f "$AGENT_DIR/install/managed-install.json" ]; then
  echo "[install-pi] updating pi"
  exec "$AGENT_DIR/bin/pi" update --self
elif [ -n "$current_pi" ]; then
  echo "[install-pi] pi already on PATH at $current_pi; skipping"
  exit 0
fi

# With a terminal, the installer asks questions and then starts pi, which would
# block install.sh. It has no flag to turn that off, but it takes the defaults
# when it cannot open /dev/tty, so run it in a session of its own. perl because
# macOS has no setsid command.
run_without_tty() {
  perl -MPOSIX=setsid -e '
    my $pid = fork // die "fork: $!";
    if ($pid) { waitpid $pid, 0; exit($? >> 8 || ($? ? 1 : 0)) }
    setsid;
    exec @ARGV or die "exec: $!";
  ' "$@"
}

echo "[install-pi] installing via https://pi.dev/install.sh"
installer=$(curl -fsSL https://pi.dev/install.sh)

# Hide the old pi from the installer, and remove it only once the new one works.
status=0
[ -z "$old_pi" ] || mv "$old_pi" "$old_pi.old"
run_without_tty sh -c "$installer" || status=$?
[ -z "$old_pi" ] || mv "$old_pi.old" "$old_pi"
[ "$status" -eq 0 ] || exit "$status"

if [ -n "$old_pi" ]; then
  echo "[install-pi] removing the old npm package $OLD_PACKAGE"
  npm uninstall -g --prefix "${old_pi%/bin/pi}" --no-fund --no-audit "$OLD_PACKAGE"
fi
