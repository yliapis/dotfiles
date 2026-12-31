#!/usr/bin/env bash
# pi-hole.sh — run Pi-hole, the ad-blocking DNS server, on this Mac.
#
#   ./scripts/pi-hole.sh install                 # install or update; start at boot
#   PIHOLE_BOOT=0 ./scripts/pi-hole.sh install   # the same, but not at boot
#   ./scripts/pi-hole.sh status
#   ./scripts/pi-hole.sh uninstall
#
# macOS only. Pi-hole needs Linux, so it runs in its official container inside a
# small Lima VM. Lima's own LaunchDaemon starts the VM at boot, before anyone
# logs in, and Docker inside the VM starts the container.
#
# Run it by hand. The name keeps it out of install.sh's scripts/install-*.sh
# glob, so no install or refresh ever opens a DNS server.

set -euo pipefail

readonly VM="pihole"
readonly IMAGE="pihole/pihole:latest"
readonly WEB_PORT=8053
# Inside the VM only. Port 53 there can belong to the VM's own resolver.
readonly VM_DNS_PORT=5300
readonly PLIST="/Library/LaunchDaemons/io.lima-vm.daemon.$VM.plist"
readonly BACKUP_DIR="$HOME/.local/state/dotfiles"
readonly BOOT="${PIHOLE_BOOT:-1}"

say() { echo "[pi-hole] $*"; }
err() { echo "[pi-hole] Error: $*" >&2; }

usage() {
  cat <<USAGE
Usage: $0 install | uninstall [--no-backup] | status

  install      install Pi-hole, or update it and keep its settings; it starts
               at boot unless PIHOLE_BOOT=0
  uninstall    save a settings backup, then delete Pi-hole and its VM
  status       show the state; exits 0 only if Pi-hole answers DNS
USAGE
}

vm_exists() { command -v limactl >/dev/null && grep -qx "$VM" <<<"$(limactl list -q 2>/dev/null)"; }
vm_running() { [ "$(limactl list --format '{{.Status}}' "$VM" 2>/dev/null)" = "Running" ]; }
in_vm() { limactl shell --workdir / "$VM" sudo "$@"; }
at_boot() { [ -e "$PLIST" ]; }

answers() {
  local reply
  reply=$(dig +short +time=1 +tries=1 @127.0.0.1 pi.hole 2>/dev/null) && [ -n "$reply" ]
}

wait_for_dns() {
  local i
  for ((i = 0; i < 90; i++)); do
    if answers; then return 0; fi
    sleep 1
  done
  err "Pi-hole does not answer on port 53. See: limactl shell $VM sudo docker logs pihole"
  return 1
}

need_terminal() {
  if ! [ -t 0 ]; then
    err "$1 needs sudo, which needs a terminal. Nothing was changed."
    return 1
  fi
}

check_ports() {
  local port
  for port in 53 "$WEB_PORT"; do
    if nc -z -w 1 127.0.0.1 "$port" >/dev/null 2>&1; then
      err "something else already uses port $port. Nothing was changed."
      echo "  Find it with: sudo lsof -nP -i :$port" >&2
      return 1
    fi
  done
}

# hostIP 0.0.0.0 is what lets other devices in, and what lets a normal user open
# port 53 on macOS. Despite the name it opens IPv6 too, so only the router's
# firewall keeps the internet out when this Mac has a public IPv6 address.
vm_config() {
  cat <<YAML
minimumLimaVersion: 2.2.0
base: template:_images/debian-13
cpus: 2
memory: 1GiB
disk: 10GiB
containerd:
  system: false
  user: false
provision:
- mode: system
  script: |
    #!/bin/sh
    command -v docker >/dev/null && exit 0
    export DEBIAN_FRONTEND=noninteractive
    apt-get update && apt-get install -y --no-install-recommends docker.io docker-cli
portForwards:
- guestPort: $VM_DNS_PORT
  hostPort: 53
  hostIP: 0.0.0.0
  proto: any
- guestPort: $WEB_PORT
  hostIP: 0.0.0.0
- guestIP: 0.0.0.0 # forward nothing else
  guestIPMustBeZero: false
  proto: any
  ignore: true
YAML
}

# Settings live in the "pihole" volume, so replacing the container keeps them.
run_container() {
  local tz
  tz=$(readlink /etc/localtime | sed 's|.*/zoneinfo/||')
  in_vm docker pull -q "$IMAGE" >/dev/null
  in_vm docker rm -f pihole >/dev/null 2>&1 || true
  in_vm docker run -d --name pihole --restart unless-stopped \
    -p "$VM_DNS_PORT:53/tcp" -p "$VM_DNS_PORT:53/udp" -p "$WEB_PORT:80/tcp" \
    -e TZ="${tz:-UTC}" -e FTLCONF_dns_listeningMode=ALL \
    -v pihole:/etc/pihole "$IMAGE" >/dev/null
}

# The daemon only looks after a VM that it started itself, so stop it first.
boot_on() {
  say "setting Pi-hole to start at boot; this asks for your password"
  if ! sudo -v; then
    err "Pi-hole is running, but does not start at boot. Run this again to finish."
    return 1
  fi
  limactl stop "$VM"
  if ! limactl autostart enable --condition=boot "$VM"; then
    limactl start --tty=false "$VM" || true
    err "could not set Pi-hole to start at boot"
    return 1
  fi
}

boot_off() {
  say "removing the start at boot; this asks for your password"
  limactl autostart disable "$VM"
}

install() {
  local new=0
  case "$BOOT" in
    0 | 1) ;;
    *)
      err "PIHOLE_BOOT must be 1 or 0, not '$BOOT'. Nothing was changed."
      return 1
      ;;
  esac
  if [ "$BOOT" = "1" ] && ! at_boot; then
    need_terminal "starting at boot" || return 1
  elif [ "$BOOT" = "0" ] && at_boot; then
    need_terminal "removing the start at boot" || return 1
  fi
  if ! vm_exists; then
    check_ports || return 1
    if ! command -v limactl >/dev/null; then brew install lima; fi
    say "creating the VM; the first run downloads a few hundred MB and can take a few minutes"
    vm_config | limactl create --tty=false --name="$VM" -
    new=1
  fi
  if [ "$BOOT" = "0" ] && at_boot; then boot_off; fi
  if ! vm_running; then limactl start --tty=false "$VM"; fi
  say "installing the newest Pi-hole"
  run_container
  wait_for_dns || return 1
  if [ "$BOOT" = "1" ] && ! at_boot; then
    boot_on || return 1
    wait_for_dns || return 1
  fi
  status
  if [ "$new" = "1" ]; then
    say "set the web password: limactl shell $VM sudo docker exec -it pihole pihole setpassword"
    say "Warning: it also answers on IPv6. Make sure your router blocks incoming IPv6 connections."
    say "no device uses Pi-hole until you set its DNS server to this Mac"
  fi
}

backup() {
  local file
  if ! vm_running; then limactl start --tty=false "$VM" || return 1; fi
  mkdir -p "$BACKUP_DIR"
  umask 077 # the backup holds the web password's hash
  file="$BACKUP_DIR/pi-hole-$(date +%Y%m%d-%H%M%S).zip"
  # Teleporter is Pi-hole's own export; the web page imports the same file.
  # shellcheck disable=SC2016 # expanded in the container, not here
  in_vm docker exec pihole sh -c \
    'cd "$(mktemp -d)" && pihole-FTL --teleporter >/dev/null && cat ./*.zip' >"$file"
  if ! unzip -tq "$file" >/dev/null 2>&1; then
    rm -f "$file"
    return 1
  fi
  say "saved the settings to $file (query history is not included)"
}

uninstall() {
  if ! vm_exists; then
    say "Pi-hole is not installed"
    return 0
  fi
  if at_boot; then need_terminal "removing the start at boot" || return 1; fi
  if [ "$1" = "1" ] && ! backup; then
    err "could not save the settings, so nothing was deleted. To delete them anyway: $0 uninstall --no-backup"
    return 1
  fi
  if at_boot; then boot_off || return 1; fi
  limactl delete --force "$VM"
  say "Pi-hole is gone. Any device that still uses this Mac for DNS cannot look up names."
  say "Lima is still installed. To remove it: brew uninstall lima"
}

status() {
  if ! vm_exists; then
    say "Pi-hole is not installed"
    return 1
  fi
  if at_boot; then say "starts at boot"; else say "does not start at boot"; fi
  if ! answers; then
    say "Pi-hole does not answer DNS"
    return 1
  fi
  say "Pi-hole answers DNS on port 53 of this Mac"
  say "settings: http://$(scutil --get LocalHostName).local:$WEB_PORT/admin"
}

if [ "$(uname -s)" != "Darwin" ]; then
  err "this is only for macOS. Nothing was changed."
  exit 1
fi
if [ "$(id -u)" = "0" ]; then
  err "run this as yourself, not with sudo; it asks for your password itself. Nothing was changed."
  exit 1
fi

case "$*" in
  install) install ;;
  uninstall) uninstall 1 ;;
  "uninstall --no-backup") uninstall 0 ;;
  status) status ;;
  -h | --help) usage ;;
  *)
    usage >&2
    exit 1
    ;;
esac
