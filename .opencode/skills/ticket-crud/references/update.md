# Update operation

Read this file for `{operation}=update`.

## Native Set Preflight

This section governs the update operation.

Reject symlinks in every path component. The target, worklist, tickets, patch
file, and legacy file must be readable regular files inside the current
worktree and outside `.git`; managed files must also be writable unless the run
is read-only.

Parse YAML strictly, rejecting duplicate keys, aliases, custom tags, and type
coercions that violate the schema. From one captured snapshot:

1. Require the declared ticket and worklist schemas and versions. Require full
   lowercase `sha256:<64-hex>` lineage, source, and ticket fingerprints.
2. Require one `ticket_set` across all artifacts. Report it as
   `consistent (opaque lineage)`, never `recomputed`. Require every ticket's
   `source.fingerprint` to equal the worklist `source_fingerprint`.
3. Require the ordered manifest's IDs and safe relative file paths to map
   one-to-one to regular native ticket files. Reject duplicate IDs or paths and
   any sibling native ticket claiming the set but absent from the manifest.
4. Validate required frontmatter order and types, required body sections,
   title heading, acceptance syntax, revision positivity, owner/reason rules,
   and the rule that every `done` ticket has all criteria checked.
5. Recompute every current ticket fingerprint from its immutable and
   definition-owned fields and body with acceptance markers normalized to
   unchecked. Require equality with ticket frontmatter; compare the manifest
   copy as projection in step 7.
6. Validate dependencies against the complete set and reject self-edges and
   cycles. Only authoritative `done` satisfies a dependency. Every current
   `in_progress` or `done` ticket MUST have all direct dependencies done.
7. Reconstruct every worklist-derived field from the tickets and compare the
   manifest and body, including group, marker, ID, title, `Where`, `Why`,
   `Done-when`, path, fingerprint, status, and revision. Structurally validate
   and preserve Item Accounting as creation history.

Before treating step 7 as fatal, classify legacy proposals. Under
`legacy=inspect|discard|import`, permit only an exact `[ ] -> [x]` body-marker
difference for an entry whose manifest record and every subfield still match
the authoritative open ticket. Parse that difference as a proposal before
ordinary projection enforcement. Any additional drift follows `{projection}`
and cannot be hidden by legacy mode.

With `{projection}=repair`, steps 1 through 6 still pass without exception.
The worklist must retain a valid schema header, lineage and source fingerprint,
an ordered unique ID/file backbone that maps one-to-one to the complete native
set, and valid complete Item Accounting. The skill may repair `ticket_count`,
manifest fingerprint/status/revision values, and projected body content. It
must abort when rank, file identity, lineage, accounting, or set completeness
would need guessing.

Classify persistence before Git safety checks:

- `tracked`: the worklist and every ticket are tracked and byte-identical to
  `HEAD` and the index at preflight.
- `local`: none of those files is tracked; capture every exact byte and mode.

Mixed persistence aborts. Every mutating run requires a stable `HEAD` and no
merge, rebase, cherry-pick, revert, or bisect in progress. `{commit}=none` may
coexist with unrelated unstaged paths but never modifies or stages them.
`{commit}=audit` additionally requires a named branch, configured identity,
empty index, and no unrelated worktree or submodule changes.

## Patch Contract

The patch root has `schema: ticket-operations/update`, `schema_version: 1`, the
exact `ticket_set`, `expected_worklist_sha256`, and a `tickets` list. Derive an
absent operation ID from canonical JSON of the normalized patch, lineage,
worklist hash, and all expected revisions and fingerprints, using sorted object
keys, ticket entries normalized to manifest rank, specified order for semantic
arrays, UTF-8, and no insignificant whitespace. With no patch, derive it from
the normalized reconciliation or legacy-import request and its expected hashes.

Each ticket entry requires `id`, `expected_revision`, `expected_fingerprint`,
`expected_status`, and a nonempty `rationale`; it also requires
`expected_owner` (`null` except when the expected status is `in_progress`).
The caller cannot set `fingerprint` directly. Duplicate IDs abort. Each entry
contains at least one operation; omitted operations preserve their current
value:

| Operation | Semantics |
|---|---|
| `definition` | Partially replace only `title`, `type`, `severity`, `estimate`, or `labels`. Derive `priority` from severity; direct priority replacement aborts. Labels become sorted unique lowercase ASCII slugs. |
| `body` | Replace complete bodies for exact keys `summary`, `context_and_evidence`, `in_scope`, `out_of_scope`, or `open_questions`. Normalize UTF-8 text to NFC and LF with one final newline. |
| `dependencies` | Supply complete `expected` and `replacement` ID arrays. Require exact IDs, reject duplicates, and render in canonical manifest rank. |
| `acceptance_criteria` | Supply complete `expected` and `replacement` text arrays. Markers are not part of these strings. |
| `acceptance_markers` | Supply equal-length complete `expected` and `replacement` boolean vectors, an `evidence` record list, and an equal-length `uncheck_reasons` list of string or null. Evidence is required for every `false -> true` index and every index when transitioning to `done`; a nonempty reason is required exactly for `true -> false`. |
| `transition` | Supply `to` and the final-state fields required by `## Ticket Schema and Lifecycle` in [ticket-contract.md](ticket-contract.md). Optional audit-only controls are `transition_note`, `reopen`, and `abandon_claim`. |
| `extensions` | Apply an RFC 7396 merge patch. Absent keys survive and explicit `null` deletes. Extensions do not enter the fingerprint. |

Reject unknown operations, line-number patches, regular expressions, fuzzy
title matching, partial list edits, and overlapping representations of the
same field. Update the rendered H1 when `title` changes. Missing operations
never mean deletion. Evidence records follow the schema in
`## Ticket Schema and Lifecycle` in [ticket-contract.md](ticket-contract.md).

One entry with any effective combination of allowed changes is one native
mutation and moves `revision: r` to `r+1`. An identical replacement is not
effective.

Definition edits invalidate evidence bound to the prior fingerprint, so they
reset every acceptance marker to unchecked. Do not combine
`acceptance_criteria` or any other definition edit with marker checks in the
same entry. Regenerate the affected manifest record and all derived worklist
content. Keep `ticket_set`, `source_fingerprint`, canonical rank, filenames,
and Item Accounting unchanged.

## Legacy Completion Proposals

Neither a managed marker mismatch nor an unmanaged legacy worklist supplies
lifecycle authority. The proposal source is the managed `WORKLIST.md` when
`{legacy_worklist}` is omitted, otherwise the supplied unmanaged read-only
file. For `inspect|import`, parse only exact `- [x] <id>: <title>` entries with
one indented `Ticket:` path. Each path must resolve without symlinks to a ticket
in the validated managed worklist; all links must resolve to this one set.
Require exact native ID and current title. If `Fingerprint`, `Revision`, or
`Status` subfields exist, require exact current values.

Treat `[ ]` as no proposal. Never use it to reopen a ticket. Reject malformed
or duplicate entries and status-like `[>]`, `[!]`, or `[-]` markers rather
than interpreting them.

`legacy=inspect` reports only. `legacy=discard` is patchless projection repair:
restore each managed marker from authoritative ticket state. `legacy=import`
requires interactive, digest-bound approval and an exact `{legacy_accept}`
record for each ID. It also requires a reachable legacy commit whose diff
contains the marker flip and a non-projection change, with matching
`Worklist-Item-Id` and `Worklist-Source` trailers. Supply the complete evidence
record for every criterion.

A checked entry whose ticket is `done` is `already-reflected`. For
`in_progress`, import one evidence-backed edge to `done` and increment revision
once. For `open`, journal two legal edges through a derived temporary owner and
finish at `done`, incrementing revision twice. Reject `blocked` and `cancelled`
proposals. A checked box never bypasses the transition graph or evidence gate.

Reject an imported ID that also appears in `{patch}`. `inspect` forbids patch,
repair, legacy acceptance, and audit commit but may inspect the narrowly
classified managed-marker drift above. `discard` requires
`projection=repair` and forbids patch and commit. Never modify an unmanaged
legacy file.

## Projection and Transaction

Render all prospective tickets and the complete worklist in memory. Preserve
unaffected ticket bytes. The worklist keeps its lineage, source fingerprint,
rank, filenames, and Item Accounting, while its manifest and body project the
prospective authoritative tickets. Validate the entire prospective set,
fingerprints, graph, and exact projection before approval. Hash canonical JSON
of the request, baseline hashes, and prospective hashes as the plan digest.
Interactive mode approves that exact digest; non-interactive mutation requires
the same value in `{approve}`.

Before ordinary projection validation, detect unresolved `ticket-execute` and
update journals and direct recovery to their owning skill. After approval,
derive a set key from canonical JSON containing the real worktree path,
set-root path, and `ticket_set`. Acquire the same OS-released per-set mutation
lock used by ticket execution at
`$(git rev-parse --git-path ticket-execute)/<set-key>/lock`. Never steal a live
or uncertain lock. Re-read every managed byte and repeat schema, graph, CAS,
`HEAD`, index, and plan-digest checks under the lock.

Before writing, atomically create and fsync a write-ahead journal under
`$(git rev-parse --git-path ticket-update)/<set-key>/<operation-id>.journal.json`.
Record request hash, approval digest, evidence, baseline `HEAD` and index,
persistence and modes, all expected revisions, exact preimages and prospective
images with hashes, write order, and commit plan. Advance phases through
`prepared`, each file replacement, `files-written`, `staged`, `committing`,
and `completed` via sibling temporary file, fsync, and atomic rename.

Both Git path literals above are frozen on-disk locations, not names to update
when this skill is renamed: the lock is shared with `ticket-execute`, and the
journal directory must stay discoverable for journals written by earlier
versions.

For each effective ticket in canonical rank, compare its exact current bytes to
the journaled preimage immediately before an atomic file replacement. Replace
the worklist last. On a detected mismatch or ordinary failure before commit,
restore every replaced path in reverse order only when its hash is a known
transaction image. Revalidate exact preimages. Unknown state stops as
`recovery-required`; never overwrite it. A crash may expose an incomplete
sequence, but the skill never reports success or starts another update until
the journal is resumed or rolled back.

Projection-only repair replaces only `WORKLIST.md`; it changes no ticket
fingerprint or revision. A combined ticket update and repair produces one
regenerated worklist and one transaction.

## Audit Commit

With `{commit}=none`, leave tracked results unstaged and local results local.
Create no Git object.

With `{commit}=audit`, create exactly one commit after all files validate:

- For `tracked`, stage only changed managed tickets and `WORKLIST.md`.
- For `local`, prove no managed path is staged and use `--allow-empty`; the
  commit binds the exact local bytes by hash.

Use `chore(tickets): update <id>` for one ticket,
`chore(tickets): update <n> tickets` for several, or
`chore(tickets): reconcile worklist` for projection-only repair. Include
transition notes and caller-supplied evidence references, then trailers for
`Ticket-Update-Id`, `Ticket-Set`, and `Ticket-Persistence`; repeat
`Ticket-Revision: <id> <r>..<r+1>` and
`Ticket-State-SHA256: <id> sha256:<hash>` for every ticket in canonical rank;
finish with `Worklist-State-SHA256: sha256:<hash>`.

Run hooks normally. Require the commit to be the sole child of the journaled
baseline, to match the approved tree and message, and to leave no unexpected
index or worktree residue. If commit fails while `HEAD` remains at baseline,
restore files and index from exact preimages. If `HEAD` moved, accept only the
exact planned child; otherwise retain the journal and report
`recovery-required`. Never amend or create a follow-up commit.

## Recovery and Idempotency

Check for a journal before ordinary projection and dirty-tree validation:

- `abort` reports its operation ID, phase, baseline, known hashes, and safe
  choices without mutation.
- `rollback` acquires the lock, requires baseline `HEAD`, and restores exact
  preimages only from recognized transaction states. It refuses to rewrite an
  expected commit.
- `resume` acquires the lock and continues without another revision increment,
  approval, or commit. Require the recorded patch, approval, write images,
  current hashes, and `HEAD` to match a known phase. If the exact planned commit
  already exists, validate it and finalize.

After final validation, convert the journal to an immutable completion receipt
containing patch, preimage, final-state, and optional commit hashes. A rerun
with the same operation ID and canonical patch hash returns `already-applied`
only when every current hash and optional commit still match the receipt.
Reusing an operation ID with different input aborts. A matching receipt whose
current state later diverged reports `previously-applied; current state
differs` and fails normal CAS. Without a matching receipt, stale expected
revisions abort rather than guessing that another update was this operation.

If all requested values and the projection already match at the expected
revision, report `unchanged`; write no journal or file and create no commit.
