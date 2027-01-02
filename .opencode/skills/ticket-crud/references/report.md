# Report format

Both operations use this format for the final report.

## Output Format

Every report names the resolved `{operation}` first, then returns that
operation's sections in order, omitting empty optional sections.

### Create

**Run Summary.** Source identifier/kind/fingerprint; template; ticket-set
fingerprint; resolved parameters; outcome (`created`, `unchanged`,
`existing-preserved`, `dry-run`, `existing-diverged`, `declined`, or
`no-items`); and all accounting counts.

**Ticket Plan.**

| ID | Title | Status | Severity | Priority | Type | Estimate | Source refs | File |
|---|---|---|---|---|---|---|---|---|

**Item Accounting.** One row per source key, including direct mappings and the
evaluated accounting equality.

**Files.** Every final path and disposition, or `None (<outcome>)`.

**Open Questions.** Every deterministic fallback or retained ambiguity;
`_None._` when empty.

**Handoff.** Name `WORKLIST.md`, state that ticket frontmatter is lifecycle
authority, all tickets start open at revision 1, and no implementation, git
history, or remote record changed.

### Update

**Run Summary.** Target and canonical worklist; opaque ticket-set identity;
operation ID; projection, legacy, interaction, persistence, commit, and
recovery modes; approval digest; outcome (`updated`, `reconciled`,
`updated-and-reconciled`, `unchanged`, `already-applied`, `inspected`,
`dry-run`, `declined`, or `recovery-required`); and selected/changed/repaired
counts.

**Validation.** Schema versions; ticket/file count; lineage consistency;
current and prospective fingerprint results; projection result or exact repair
class; dependency and cycle results; lifecycle invariants; persistence and Git
safety.

**Plan.** One row per selected ticket: rank, ID, expected and prospective
status/revision/fingerprint, edit classes, transition, acceptance reset or
evidence disposition, and final dependencies. Include a projection-only row
when applicable.

**Legacy Proposals.** One row per checked legacy entry: native link, current
state, eligibility, explicit acceptance, and disposition. Label every evidence
reference `caller-supplied; not executed`.

**Lifecycle Evidence.** For each marker check or completion transition, list
criterion, fingerprint, observed tree, evidence kind/ref/result, validation
disposition, and the `caller-supplied; not executed` label.

**Transaction.** Approval result; lock and journal/receipt location; changed
managed paths and before/after hashes; rollback or recovery state; final
full-set validation.

**Commit.** Commit SHA and subject, staged managed paths or local state hashes,
and revision ranges; or `none`.

**Recovery.** When applicable, report phase, recognized hashes, action, result,
retained journal/receipt, and safe next operation.

**Handoff.** List final status/revision/fingerprint for each changed ticket and
whether the tracked set is unstaged or committed. State that the skill
performed no ticket implementation or acceptance execution and made no tracker,
branch, worktree, merge, push, pull-request, tag, or other remote change.
