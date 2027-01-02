---
name: ticket-crud
description: "Create a new local Markdown ticket set and WORKLIST.md from an analysis, review, plan, or checklist, and update lifecycle state, definitions, or the worklist projection of an existing set. Use when the user asks to create tickets, ticketize findings, break work into ticket files, persist a local backlog, or to change ticket status, owner, reason, metadata, body, acceptance criteria, or dependencies, or to reconcile a worklist. Do not use to implement or verify ticket work, or to operate an external tracker."
argument-hint: "[operation] [dry_run] [source] [ticket_template] [granularity] [min_severity] [id_prefix] [output_dir] [on_existing] [-i] [target] [patch] [projection] [legacy] [legacy_worklist] [legacy_accept] [mode] [approve] [operation_id] [commit] [recovery]"
arguments: [operation, dry_run, source, ticket_template, granularity, min_severity, id_prefix, output_dir, on_existing, target, patch, projection, legacy, legacy_worklist, legacy_accept, mode, approve, operation_id, commit, recovery]
license: MIT
---

# Ticket CRUD

## Activation

Use this skill for the create and update halves of the local ticket lifecycle.
It supersedes `ticket-create`, `ticket-update`, and `ticket-breakdown`.

| Letter | Operation | Mechanism |
|---|---|---|
| C | create | `{operation}=create` renders one new managed set from one source |
| R | read | `{dry_run}=true` on either operation, or `{legacy}=inspect`, reports without writing |
| U | update | `{operation}=update` applies an explicit patch to an existing set |
| D | delete | a `cancelled` transition on a native set, or `backlog task archive` on a Backlog.md set; neither destroys a ticket file |

Implementation, acceptance verification, and per-ticket commits belong to
`ticket-execute`. Do not use this skill to produce the source analysis, operate
GitHub/Jira/Linear, implement ticket scope, execute acceptance, or answer a
request that merely asks what to change.

The update operation additionally requires an existing local set whose tickets
declare `ticket-operations/ticket` schema version `1` and whose managed
`WORKLIST.md` declares `ticket-operations/worklist` schema version `1`. Do not
activate it for tracker records or unchecked prose tasks.

A Backlog.md-managed set (a directory governed by a Backlog.md `config.yml`)
is not a native set. Do not render native ticket files or a `WORKLIST.md` into
it. Apply this skill's derivation, transition, and evidence rules to such
tickets, but perform every change through the `backlog` CLI (`backlog task
create`, `backlog task edit`) per that directory's `AGENTS.md`, and never
hand-edit its task files.

## Task

**Create.** Capture one `{source}` snapshot, extract and normalize every work
item, render one versioned Markdown ticket per resulting item through
[./TICKET_TEMPLATE.md](./TICKET_TEMPLATE.md), and generate a compatible
`WORKLIST.md` projection. Render and validate the complete set in memory before
publishing it atomically.

The same canonical source, template bytes, and semantic parameters MUST produce
the same ticket definitions, ids, filenames, ordering, and set identity. Do not
use timestamps, randomness, ambient git state, directory enumeration order, or
free-form paraphrasing in generated artifacts.

**Update.** Resolve one native set, validate it from a single snapshot, apply
an explicit patch with compare-and-swap protection, and regenerate
`WORKLIST.md` from the prospective authoritative tickets. A multi-ticket update
is one journaled transaction: publish every planned image or restore every
preimage.

Ticket frontmatter and acceptance markers hold lifecycle state. `WORKLIST.md`
is a projection and selection surface. Its marker, status, revision, or
fingerprint never overrides a ticket.

## Parameters

- `{operation}` — `create` | `update`. Optional when exactly one of `{source}`
  or `{target}` is supplied; that parameter then selects the operation.
  Supplying both, neither, or a parameter belonging to the other operation
  aborts.
- `{dry_run}` — optional boolean, default `false`. Create: complete
  resolution, rendering, validation, accounting, and collision checks, then
  write nothing. Update: resolve, validate, render, and report the complete
  prospective transaction, but acquire no lock, write no journal or file,
  request no approval, stage nothing, and create no commit.

### Create

- `{source}` — required work-item source. `{analysis}` is a compatibility
  alias; supplying both aborts. Accepts one UTF-8 Markdown file, a directory of
  `*.md` files, a reference to prior chat content, or inline items separated by
  newlines or semicolons.
- `{ticket_template}` — optional path, default: this skill's
  [./TICKET_TEMPLATE.md](./TICKET_TEMPLATE.md). Read it on every invocation.
- `{granularity}` — `one-to-one` | `split-composites` | `theme-grouped`;
  optional, default `split-composites`.
- `{min_severity}` — `critical` | `major` | `minor` | `nit`; optional, default
  includes all. `unclassified` items always remain.
- `{id_prefix}` — optional, default `TKT`; MUST match
  `^[A-Z][A-Z0-9]{1,9}$`. IDs are `<prefix>-NNN`, expanding beyond three
  digits without truncation.
- `{output_dir}` — optional destination, default
  `.ai-coding-artifacts/tickets/<source-slug>/`, resolved from the workspace
  root. It MUST NOT equal or sit inside a source directory, be a symlink, or
  resolve to the workspace root or `.git`.
- `{on_existing}` — `reuse` | `error` | `new-set`; optional, default `reuse`.
  See `## Existing Sets and Publication` in
  [references/create.md](references/create.md).
- `-i` / `--interactive` — optional. Show the validated plan once and require
  approval before publication.

Compatibility parameters are intentionally narrow:

- `{persistence}=files` and `{emit_worklist}=true` are accepted as no-ops.
- `{persistence}=chat`, `{emit_worklist}=false`, and unknown parameters abort.

### Update

- `{target}` — required path inside the current Git worktree. Accept a native
  ticket, its managed `WORKLIST.md`, or a directory containing exactly that
  file. Reject URLs, tracker identifiers, chat references, inline tickets, and
  recursive directory guessing.
- `{patch}` — a strict YAML or JSON mapping supplied inline or by a read-only
  file inside the worktree. Optional only for projection-only reconciliation,
  legacy inspection, or recovery. See `## Patch Contract` in
  [references/update.md](references/update.md).
- `{projection}` — `require` | `repair`; optional, default `require`.
  `require` rejects worklist drift except a checked-marker proposal explicitly
  inspected or imported through `{legacy}`. `repair` permits only the
  reconstructible projection drift that `## Native Set Preflight` defines in
  [references/update.md](references/update.md).
- `{legacy}` — `reject` | `inspect` | `discard` | `import`; optional, default
  `reject`. `inspect` reports eligible proposals without mutation. `import`
  converts only entries named by `{legacy_accept}` into native lifecycle
  transactions.
- `{legacy_worklist}` — optional path to one unmanaged read-only Markdown
  worklist for `legacy=inspect|import`. When omitted, those modes inspect
  checked-marker drift in the managed `WORKLIST.md` itself.
- `{legacy_accept}` — strict YAML or JSON list required for `legacy=import`.
  Each record supplies exact `id`, `expected_revision`,
  `expected_fingerprint`, `expected_owner`, and one exact evidence record per
  acceptance criterion.
- `{mode}` — `interactive` | `non-interactive`; optional, default
  `interactive`. Interactive mutation presents one complete plan and requires
  approval. Non-interactive mutation requires `{approve}`.
- `{approve}` — exact `sha256:<64-hex>` plan digest from a prior dry run;
  required only for non-interactive mutation.
- `{operation_id}` — optional identifier matching
  `^[A-Za-z0-9._-]{1,64}$`; otherwise derive the full request hash.
- `{commit}` — `none` | `audit`; optional, default `none`. `audit` creates one
  local Conventional Commit for the whole transaction. See `## Audit Commit` in
  [references/update.md](references/update.md). It never pushes.
- `{recovery}` — `abort` | `resume` | `rollback`; optional, default `abort`.
  This applies only to a valid interrupted update journal for this set.

Unknown parameters, duplicate keys, invalid values, or conflicting modes abort
before side effects.

## Success Criteria

### Create

- [ ] Validate parameters, source, template, schemas, accounting, dependencies,
      destination, and the complete write set before the first filesystem
      mutation.
- [ ] Account for every extracted source item exactly once as
      `ticketed(<id>)`, `split-into(<ids>)`, `merged-into(<ids>)`,
      `filtered(<reason>)`, or `already-done`.
- [ ] Every ticket starts with the canonical ticket schema, `status: open`,
      `owner: null`, `status_reason: null`, and `revision: 1`.
- [ ] Every ticket cites at least one source ref and contains no invented fact.
- [ ] `WORKLIST.md` validates as the projection of every rendered ticket and
      keeps the legacy `Where`, `Why`, `Done-when`, and `Ticket` fields.
- [ ] Identical definitions yield byte-identical new artifacts. A matching
      existing managed set preserves explicit lifecycle and definition updates
      rather than resetting them.
- [ ] Zero extracted items reports `_No work items found._` and writes nothing.

### Update

- [ ] Validate the complete schema, lineage, file manifest, current ticket
      fingerprints, lifecycle invariants, dependency graph, persistence mode,
      and current or repairable projection before the first side effect.
- [ ] Select tickets only by exact ID and process them in canonical manifest
      rank, independent of patch order or directory enumeration.
- [ ] Require the patch's `ticket_set` and every selected ticket's expected
      revision, fingerprint, and status to match before writing.
- [ ] Increment each effectively patched ticket exactly once. Recompute its
      fingerprint exactly when its definition changes. Projection-only repair
      increments no ticket.
- [ ] Enforce the transition graph, owner/reason invariants, acceptance
      evidence gates, marker-reset rules, and special handling for
      `in_progress`, `done`, and `cancelled`.
- [ ] Reject missing, duplicate, self, cross-set, or cyclic dependencies in the
      complete prospective graph.
- [ ] Validate every prospective ticket and the regenerated worklist in memory,
      then publish through one locked, crash-recoverable transaction.
- [ ] Preserve tracked versus local persistence. An optional audit commit
      contains or cryptographically binds every final lifecycle artifact.
- [ ] A replay with the same operation identity and final hashes reports
      `already-applied`; an effective no-op writes nothing and changes no
      revision.

### Both operations

- [ ] Perform no implementation, tracker, branch, worktree, merge, push, or
      pull-request operation. Create additionally stages and commits nothing.

## Guardrails

### Both operations

- MUST NOT call a tracker, tracker MCP tool, or external write API; create or
  switch a branch or worktree; merge; push; open a pull request; create a tag;
  or spawn an agent.
- MUST apply this skill's version-1 schema, identity, body, lifecycle, and
  worklist contracts. Fail closed on unknown schema names or versions.
- MUST NOT implement or verify a ticket, run acceptance commands, or inspect
  implementation to declare a criterion met.
- MUST NOT infer completion from code, commits, a checked worklist marker, old
  output, or user intent.
- MUST NOT invent evidence, scope, dependencies, test commands, or completion.

### Create

- MUST keep `{source}` and `{ticket_template}` read-only.
- MUST use the fixed fallbacks in [references/create.md](references/create.md)
  for absent values and report them under
  Open Questions.
- MUST NOT mutate an existing ticket set, including to repair its worklist.
  Repair belongs to the update operation.
- MUST NOT overwrite, append to, delete, or numerically suffix existing paths.
- MUST publish all artifacts or none; temporary paths are invocation-owned.
- Scope: one source snapshot to one new local ticket set.

### Update

- MUST NOT change `schema`, `schema_version`, `ticket_set`, `id`, `source`, or
  `source_fingerprint`; rename ticket files; reorder manifest rank; or rewrite
  Item Accounting.
- MUST NOT edit repository content outside the managed set. Lock, journal,
  receipt, and optional commit metadata are the only non-set writes.
- MUST NOT overwrite unknown concurrent state, steal a live or uncertain lock,
  adopt an unjournaled claim, or recover a `ticket-execute` transaction.
- MUST preserve unknown `extensions` keys. Update them only through an explicit
  RFC 7396 merge patch; `null` deletes the named key.
- MUST apply only explicit replacements. Never paraphrase body text or infer
  scope, acceptance text, metadata, dependencies, or lifecycle evidence.
- MUST stage only transaction-owned paths. Never use broad add, clean, reset,
  checkout, amend, rebase, or history-rewriting commands.
- A `done` transition needs the explicit evidence references that
  [references/ticket-contract.md](references/ticket-contract.md) defines.

## Contract References

The contracts are in `references/`. They are part of this skill, and every MUST
in them applies. Before you do a step that uses a contract, read the complete
file. Do not work from memory or from a part of the file.

| File | Read it for | Contents |
|---|---|---|
| [references/ticket-contract.md](references/ticket-contract.md) | both operations | ticket fields, statuses, transitions, acceptance evidence, fingerprints, and `ticket_set` |
| [references/worklist-contract.md](references/worklist-contract.md) | both operations | `WORKLIST.md` frontmatter, entries, markers, and Item Accounting |
| [references/create.md](references/create.md) | create only | source snapshot, extraction, field values, template tokens, existing sets, and publication |
| [references/update.md](references/update.md) | update only | preflight, patch, legacy proposals, transaction, audit commit, and recovery |
| [references/report.md](references/report.md) | both operations | sections of the final report |

If a contract file is missing or you cannot read it, stop before the first write.

## Workflow

### Create

1. Check activation, resolve `{operation}`, and validate scalar parameters.
   Then read `ticket-contract.md`, `worklist-contract.md`, and `create.md`.
2. Read and validate the template.
3. Capture and canonicalize the source snapshot.
4. Extract source items and initialize total accounting.
5. Merge, split, group, filter, derive, order, assign IDs, and resolve
   dependencies.
6. Compute fingerprints; render all tickets and `WORKLIST.md` in memory.
7. Validate schemas, sections, tokens, references, dependency graph,
   projection, filenames, and accounting.
8. Apply existing-set policy. Return for `unchanged`, `existing-preserved`, or
   `existing-diverged`.
9. Render the plan. Stop for `{dry_run}` or declined interactive approval.
10. Publish atomically and byte-compare every final file with validated memory.
11. Report in the format of `report.md`, without implying that ticket work was
    implemented.

### Update

1. Check activation, resolve `{operation}`, validate parameters, and resolve
   the target without following symlinks. Then read `ticket-contract.md`,
   `worklist-contract.md`, and `update.md`.
2. Detect and validate any recovery journal.
3. Snapshot and preflight schemas, lineage, tickets, dependencies, persistence,
   Git state, and the exact class of every projection difference.
4. Parse optional legacy proposals before enforcing projection policy; then
   parse the patch and resolve exact selected IDs in canonical rank.
5. Apply deterministic patch and lifecycle rules in memory. Recompute affected
   fingerprints, increment effective ticket revisions once, and reject cycles.
6. Regenerate the manifest and worklist projection while preserving lineage
   and creation accounting. Validate the complete prospective set.
7. Render the plan and full managed-file diff. Stop for dry run or declined
   approval.
8. Lock, revalidate exact bytes and CAS fields, create the journal, and replace
   every planned file as one recoverable transaction.
9. Create the optional audit commit, validate final files, projection, Git
   state, and hashes, then finalize the receipt.
10. Report administrative changes in the format of `report.md`, without implying
    implementation or verified acceptance.
