# Misc leftovers archive

Two miscellaneous historical artifacts archived during the worktree-cleanup pass.
Their raw diffs were removed from the tree; commit `7c725fd` is the last one that
contains them.

## dual-licensing/
The `dual-licensing-apache-ccby` branch added `CONTRIBUTING.md` (and patched
`.gitignore` + `Brewfile`) as part of an aborted dual-licensing exploration.
Preserved here:
- `CONTRIBUTING.md` — the proposed contributor doc verbatim

Removed: `full.diff` — the complete diff vs main (includes Brewfile/gitignore tweaks)

## dotfiles-pre-symlink-3c99292.diff (removed)
Four identical detached-HEAD worktrees (i8mfY, k3yBl, KNpHD, p10et) all sat at
commit `3c99292 fix: update net-tools to only install on linux platforms`, the
era before `.cursor/commands` and `.cursor/skills` were converted to symlinks.
The diff captured their cumulative state vs main (mostly directory
shape differences in `.cursor/`).

Source branches/worktrees have been deleted.
