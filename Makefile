# Makefile — thin convenience wrapper so `make install`, `make refresh`,
# `make sync`, `make sync-cursor`, `make sync-agents`, `make sync-pi`,
# `make mirrors`, `make mirrors-check`, `make skills-index`,
# `make skills-index-check`, `make commands-index`,
# `make commands-index-check`, `make remote-login`, `make remote-login-off`,
# `make remote-login-status`, `make local-dns`, `make pi-hole`,
# `make pi-hole-status`, `make pi-hole-uninstall`, `make glances-web`,
# `make glances-web-password`, `make glances-web-status`,
# `make glances-web-restart`, `make glances-web-uninstall`,
# `make headless-check`, `make always-on`, `make tailscale-headless`,
# `make bootstrap-mac-gui`, `make dry-run`, `make status`,
# `make unlink`, `make clean`, `make sync-help`, and `make help` (default) all
# work without the user having to remember the flag set.
#
# These scripts do the work, and this Makefile only translates target names into
# their invocations:
#
#   scripts/sync-coding-tools.sh    home-dir sync: the single source of truth
#                                   for copy-mode (rsync) and symlink-mode
#                                   logic, the audit log, and --unlink.
#                                   Symlink mode is CLI-only (--mode symlink);
#                                   there is no make wrapper for it.
#   scripts/sync-project-mirrors.sh repo-root project mirrors: regenerates
#                                   {.cursor,.claude,.opencode}/{commands,
#                                   skills,agents}, .agents/skills, and
#                                   .pi/prompts from ai-coding/plugins/.
#   scripts/gen-artifact-index.sh   ai-coding/indexes/<kind>.md: regenerates the
#                                   skills or commands census from
#                                   ai-coding/plugins/.
#   scripts/remote-login.sh         this machine's SSH server: on, off, status.
#   scripts/local-dns.sh            this Mac's name.local: set, revert, show.
#   scripts/pi-hole.sh              Pi-hole in a small VM: install, status,
#                                   uninstall.
#   scripts/glances-web.sh          Glances system monitor as a web page:
#                                   password, install, status, restart,
#                                   uninstall.
#   scripts/headless-check.sh       read-only: is this Mac ready to run
#                                   unattended?
#   scripts/macos-always-on.sh      no idle sleep, restart after a power cut.
#   scripts/install-tailscale.sh    with TAILSCALE_HEADLESS=1: tailscaled at
#                                   boot. TURNS OFF FILEVAULT.
#   scripts/bootstrap-mac-gui.sh    this Mac's scroll direction, Dock, and dark
#                                   mode. Replaces the Dock.

# GNU Make ignores $SHELL from the environment and defaults to /bin/sh.
# Honor the user's login shell when make's SHELL was not set on the command line.
ifneq ($(origin SHELL),command line)
SHELL := $(shell printf '%s' "$${SHELL:-/bin/sh}")
endif
.SHELLFLAGS := -eu -c
.DEFAULT_GOAL := help

SCRIPT := ./scripts/sync-coding-tools.sh
MIRROR_SCRIPT := ./scripts/sync-project-mirrors.sh
INDEX_SCRIPT := ./scripts/gen-artifact-index.sh
REMOTE_LOGIN_SCRIPT := ./scripts/remote-login.sh
BREW_BUNDLE ?= 1
SYNC_CODING_TOOLS ?= 1
SYNC_CODING_TOOLS_DEST ?= $(HOME)

.PHONY: help install refresh sync-help sync sync-cursor sync-claude sync-opencode sync-agents sync-pi dry-run status unlink clean mirrors mirrors-check skills-index skills-index-check commands-index commands-index-check remote-login remote-login-off remote-login-status local-dns pi-hole pi-hole-status pi-hole-uninstall glances-web glances-web-password glances-web-status glances-web-restart glances-web-uninstall headless-check always-on tailscale-headless bootstrap-mac-gui

install:        ## Run initial dotfiles install (./install.sh; Brewfile on; coding-tools sync on)
	@BREW_BUNDLE="$(BREW_BUNDLE)" SYNC_CODING_TOOLS="$(SYNC_CODING_TOOLS)" SYNC_CODING_TOOLS_DEST="$(SYNC_CODING_TOOLS_DEST)" ./install.sh

refresh:        ## Run ./install.sh --refresh (coding-tools sync on)
	@SYNC_CODING_TOOLS="$(SYNC_CODING_TOOLS)" SYNC_CODING_TOOLS_DEST="$(SYNC_CODING_TOOLS_DEST)" ./install.sh --refresh

help:  ## Print Makefile targets (GNU Make owns make -h / make --help; use make sync-help for the sync script)
	@printf 'Usage: make [TARGET]\n'
	@printf '(make -h and make --help are handled by GNU Make itself; use make sync-help for the sync script only.)\n\nTargets:\n'
	@awk 'BEGIN {FS = ":.*## "} \
	      /^[a-zA-Z][a-zA-Z0-9_-]*:.*## / {printf "  %-21s %s\n", $$1, $$2}' \
	      $(MAKEFILE_LIST) | LC_ALL=C sort

sync-help:      ## Print sync script usage (same as ./scripts/sync-coding-tools.sh -h / --help)
	@$(SCRIPT) --help

sync:           ## Copy-sync everything to all configured tools
	@SYNC_CODING_TOOLS_DEST="$(SYNC_CODING_TOOLS_DEST)" $(SCRIPT)

sync-cursor:    ## Copy-sync only Cursor targets
	@SYNC_CODING_TOOLS_DEST="$(SYNC_CODING_TOOLS_DEST)" $(SCRIPT) --targets cursor

sync-claude:    ## Copy-sync only Claude targets
	@SYNC_CODING_TOOLS_DEST="$(SYNC_CODING_TOOLS_DEST)" $(SCRIPT) --targets claude

sync-opencode:  ## Copy-sync only OpenCode targets
	@SYNC_CODING_TOOLS_DEST="$(SYNC_CODING_TOOLS_DEST)" $(SCRIPT) --targets opencode

sync-agents:    ## Copy-sync .agents skills and the Codex plugin marketplace
	@SYNC_CODING_TOOLS_DEST="$(SYNC_CODING_TOOLS_DEST)" $(SCRIPT) --targets agents

sync-pi:        ## Copy-sync only pi prompt templates (pi skills come from sync-agents)
	@SYNC_CODING_TOOLS_DEST="$(SYNC_CODING_TOOLS_DEST)" $(SCRIPT) --targets pi

mirrors:        ## Regenerate the repo-root project mirrors from ai-coding/plugins
	@$(MIRROR_SCRIPT)

mirrors-check:  ## Fail if a project mirror drifted from its source (no writes)
	@$(MIRROR_SCRIPT) --check

skills-index:   ## Regenerate ai-coding/indexes/skills.md from ai-coding/plugins
	@$(INDEX_SCRIPT) --kind skills

skills-index-check: ## Fail if the skills index drifted from ai-coding/plugins (no writes)
	@$(INDEX_SCRIPT) --kind skills --check

commands-index: ## Regenerate ai-coding/indexes/commands.md from ai-coding/plugins
	@$(INDEX_SCRIPT) --kind commands

commands-index-check: ## Fail if the commands index drifted from ai-coding/plugins (no writes)
	@$(INDEX_SCRIPT) --kind commands --check

remote-login:   ## Turn this Mac's SSH server on, now and after every reboot
	@$(REMOTE_LOGIN_SCRIPT) on

remote-login-off: ## Turn this Mac's SSH server off
	@$(REMOTE_LOGIN_SCRIPT) off

remote-login-status: ## Show whether SSH is on (always exits 0; use the script for its exit code)
	@$(REMOTE_LOGIN_SCRIPT) status || true

local-dns:      ## Show this Mac's name.local; HOSTNAME=mybox sets it, REVERT=1 restores the original
	@./scripts/local-dns.sh

pi-hole:        ## Install or update Pi-hole (DNS ad blocker), started at boot; PIHOLE_BOOT=0 skips boot
	@./scripts/pi-hole.sh install

pi-hole-status: ## Show whether Pi-hole answers DNS (always exits 0; use the script for its exit code)
	@./scripts/pi-hole.sh status || true

pi-hole-uninstall: ## Back up Pi-hole's settings, then delete it
	@./scripts/pi-hole.sh uninstall

glances-web:    ## Serve Glances (system monitor) at name.local/glances, started at boot
	@./scripts/glances-web.sh install

glances-web-password: ## Set or change the Glances web password; run make glances-web afterwards
	@./scripts/glances-web.sh password

glances-web-status: ## Show whether the Glances page works (always exits 0; use the script for its exit code)
	@./scripts/glances-web.sh status || true

glances-web-restart: ## Restart Glances, for example after an upgrade
	@./scripts/glances-web.sh restart

glances-web-uninstall: ## Stop serving Glances; keeps the password hash
	@./scripts/glances-web.sh uninstall

headless-check: ## Check whether this Mac is ready to run unattended (no writes); fail if not
	@./scripts/headless-check.sh

always-on:      ## Stop this Mac going to sleep when idle; restart it after a power cut
	@./scripts/macos-always-on.sh

tailscale-headless: ## Run Tailscale at boot, without the app; TURNS OFF FILEVAULT (disk encryption)
	@TAILSCALE_HEADLESS=1 ./scripts/install-tailscale.sh

bootstrap-mac-gui: ## Set this Mac's scroll direction, Dock, and dark mode; replaces the Dock
	@./scripts/bootstrap-mac-gui.sh

dry-run:        ## Show what `make sync` would do (no filesystem writes)
	@SYNC_CODING_TOOLS_DEST="$(SYNC_CODING_TOOLS_DEST)" $(SCRIPT) --dry-run

status:         ## Show what is out-of-sync between repo and home
	@SYNC_CODING_TOOLS_DEST="$(SYNC_CODING_TOOLS_DEST)" $(SCRIPT) --dry-run --verbose

unlink:         ## Reverse a previous sync (remove symlinks/copies; restore backups)
	@SYNC_CODING_TOOLS_DEST="$(SYNC_CODING_TOOLS_DEST)" $(SCRIPT) --unlink

clean: unlink   ## Alias for `make unlink`
