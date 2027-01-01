---
id: TKT-069
title: Declare skill and command parameters in Claude frontmatter
status: Done
assignee: []
created_date: '2027-01-01T08:41:55Z'
updated_date: '2027-01-01T08:44:05Z'
field_updated_at:
  status: '2027-01-01T08:44:05.832Z'
  content: '2027-01-01T08:44:05.832Z'
labels:
  - ai-coding
  - skills
  - estimate:S
dependencies: []
references:
  - https://code.claude.com/docs/en/skills.md
  - AGENTS.md
  - ai-coding/plugins
priority: medium
type: feat
ordinal: 66000
workflow_history:
  - at: '2027-01-01T08:41:56Z'
    status: In Progress
  - at: '2027-01-01T08:44:05Z'
    from: In Progress
    status: Done
    checked: {ac: [1, 2, 3, 4, 5, 6]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Skills and commands document their parameters only in the body, so Claude Code autocomplete shows no expected arguments. Claude Code reads two frontmatter fields for this: `argument-hint` and `arguments`.

### Intended behavior

- Every skill and command with parameters declares both fields, in the form the Claude Code skill docs show: `argument-hint: "[component] [from] [to]"` and `arguments: [component, from, to]`.
- `arguments` names every parameter a user can set, in body order. Aliases and values the user cannot set are left out.
- `argument-hint` shows the same list plus flags such as `-i`. It uses `[name=...]` where the body accepts only a `key=value` token.
- Commands, which had no frontmatter, gain a header with these fields only.

### Constraint

`$name` placeholders expand by position. Bodies take `key=value` tokens and free text, so a placeholder would receive the wrong value. Bodies keep `{name}`, and Claude Code then appends the full text as `ARGUMENTS: ...`.

### Out of scope

- Changes to what any parameter does, and parameters for skills that document none: conventional-commits, minimal-diffs, excalidraw-diagrams, flint-chart-author, simple-english, stop-slop.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Every skill and command with parameters has argument-hint, and arguments unless its only parameter is a flag; the other six skills are unchanged
- [x] #2 arguments equals the user-settable parameters documented in the body, in body order, and argument-hint lists the same names plus flags
- [x] #3 Every header parses as strict YAML with argument-hint a string and arguments a list of strings, and no body text changed
- [x] #4 Claude Code delivers the full typed arguments to a command and a skill that declare the new fields
- [x] #5 OpenCode and pi still load the changed commands and skills
- [x] #6 AGENTS.md states the header rule; make mirrors-check, skills-index-check and commands-index-check pass
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
### Evidence (2027-01-01, on top of main @ d33b8aa)

- A throwaway checker derived the parameter names and flags from each body and compared them with the header, parsed as strict YAML: 22 files with parameters match, 6 without are unchanged, and every body is identical to main.
- Claude Code 2.1.358, run with all tools disabled: `/merge-commit-push feat/x main remote=upstream` and `/worktree-task "fix the bug" base_branch=dev` each ended with the full `ARGUMENTS: ...` text, and `/research-artifact` expanded `$ARGUMENTS` in place.
- OpenCode 1.19.6 loaded 11 of 11 commands, and 17 of 17 skills with an isolated home. pi 1.12.0 loaded 11 prompts and 17 skills.
- `claude plugin validate` passes for the marketplace and all ten plugins. Commands still warn, now for a missing `description` instead of missing frontmatter.
- `make mirrors-check`, `skills-index-check` and `commands-index-check` pass.

Not tested: Cursor and Codex. Claude.ai uploads and the Skills API reject `argument-hint`; this repo does not use them.

`prompt-template-library` has only a flag, so it has `argument-hint` and no `arguments`. `ticket-crud` leaves out its two compatibility no-ops, `persistence` and `emit_worklist`.
<!-- SECTION:NOTES:END -->
