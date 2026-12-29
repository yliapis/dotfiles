---
id: TKT-060
title: Drop github.copilot-chat from Brewfile now that VS Code bundles it
status: Done
assignee: []
created_date: '2026-12-29T23:01:58Z'
updated_date: '2026-12-29T23:02:27Z'
field_updated_at:
  status: '2026-12-29T23:02:27.974Z'
  content: '2026-12-29T23:02:27.974Z'
labels:
  - brewfile
  - refresh
  - estimate:XS
dependencies: []
references:
  - Brewfile:217-218
  - install.sh:286-289
modified_files:
  - Brewfile
priority: high
type: fix
ordinal: 57000
workflow_history:
  - at: '2026-12-29T23:02:00Z'
    status: To Do
  - at: '2026-12-29T23:02:10Z'
    from: To Do
    status: In Progress
  - at: '2026-12-29T23:02:27Z'
    from: In Progress
    status: Done
    checked: {ac: [1, 2, 3]}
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
- [x] #1 Brewfile has no github.copilot-chat line and no empty vscode section left behind
- [x] #2 brew bundle with the repo Brewfile and the install.sh environment exits 0
- [x] #3 Copilot Chat is still present in VS Code as a built-in extension
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Verified 2026-12-29 on macOS with Homebrew 7.0.24 and VS Code 1.128.0.

- AC1: `grep -c vscode Brewfile` prints 0; the section header and separator are gone too.
- AC2: `brew bundle` on a Brewfile with only the old line exits 1 with the downgrade error. After the edit, `brew bundle --file=Brewfile` with `HOMEBREW_NO_UPGRADE_AUTO_UPDATES_CASKS=1` exits 0: `157 Brewfile dependencies now installed.`
- AC3: the VS Code app bundle has `extensions/copilot` = copilot-chat 0.56.0.
<!-- SECTION:NOTES:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Removed the vscode section from Brewfile. brew bundle exits 0 again, and Copilot Chat comes from VS Code itself.
<!-- SECTION:FINAL_SUMMARY:END -->
