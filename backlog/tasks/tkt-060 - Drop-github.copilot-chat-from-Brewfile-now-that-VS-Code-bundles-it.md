---
id: TKT-060
title: Drop github.copilot-chat from Brewfile now that VS Code bundles it
status: To Do
assignee: []
created_date: '2026-12-29T23:01:58Z'
labels:
  - brewfile
  - refresh
  - estimate:XS
dependencies: []
references:
  - Brewfile:217-218
  - install.sh:286-289
priority: high
type: fix
ordinal: 57000
workflow_history:
  - at: '2026-12-29T23:02:00Z'
    status: To Do
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
`make refresh` exits 1 because `brew bundle` fails on `vscode "github.copilot-chat"`. VS Code 1.128.0 ships Copilot Chat as a built-in extension (0.56.0). The marketplace copy is older (0.48.1), so the forced upgrade that brew bundle runs for an already-listed extension is rejected as a downgrade.

### Evidence (main @ bac1070, 2026-12-29)

- Refresh log: `Upgrading github.copilot-chat failed.`, `1 Brewfile dependency failed to install.`, `make: *** [refresh] Error 1`.
- Reproduced in an isolated VS Code profile with `code --install-extension github.copilot-chat --force`: `is a built-in extension with version '0.56.0' and cannot be downgraded to version '0.48.1'`, exit 1.
- `code --uninstall-extension github.copilot-chat` does not help: `is a Built-in extension and cannot be uninstalled`.
- Side effect of keeping it: as the only `vscode` line, it makes `brew bundle cleanup` list 28 other VS Code extensions for removal (see TKT-028).

### Scope

- The `vscode settings` section at the end of `Brewfile`.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Brewfile has no github.copilot-chat line and no empty vscode section left behind
- [ ] #2 brew bundle with the repo Brewfile and the install.sh environment exits 0
- [ ] #3 Copilot Chat is still present in VS Code as a built-in extension
<!-- AC:END -->
