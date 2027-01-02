# Ticket contract

Both operations use this contract. `ticket-execute` reads it too.

## Ticket Schema and Lifecycle

Ticket frontmatter is authoritative. Required fields, in order:

| Field | Creation value or constraint | Ownership |
|---|---|---|
| `schema` | `ticket-operations/ticket` | immutable |
| `schema_version` | `1` | immutable |
| `ticket_set` | creation fingerprint and stable lineage | immutable |
| `id` | assigned ID | immutable |
| `fingerprint` | definition fingerprint | derived definition identity |
| `title` | derived title | definition |
| `status` | `open` | lifecycle |
| `status_reason` | `null` | lifecycle |
| `owner` | `null` | lifecycle |
| `revision` | `1` | lifecycle |
| `type` | Conventional Commits type | definition |
| `severity` | normalized severity | definition |
| `priority` | fixed mapping | definition |
| `estimate` | `XS|S|M|L|XL` | definition |
| `labels` | sorted unique list | definition |
| `source` | `kind`, `identifier`, `fingerprint`, `refs` | immutable |
| `dependencies` | same-set IDs | definition |
| `extensions` | empty mapping; preserve unknown nested keys | extension |

Body section text is definition-owned. Acceptance checkbox markers are
lifecycle-owned; their text is definition-owned. Callers cannot assign
`fingerprint`: the update operation recomputes it after an explicit definition
change, while `ticket-execute` preserves it. Extensions change only through an
explicit merge patch and remain excluded from the fingerprint.

Allowed statuses are `open`, `in_progress`, `blocked`, `done`, and
`cancelled`. Allowed status edges are:

- `open -> in_progress|blocked|cancelled`
- `in_progress -> open|blocked|done|cancelled`
- `blocked -> open|in_progress|cancelled`
- `done|cancelled -> open` only with an explicit `reopen: true`

Final state invariants are:

| Status | Owner | Status reason | Acceptance |
|---|---|---|---|
| `open` | `null` | `null` | any valid marker vector |
| `in_progress` | required nonempty string | `null` | any valid marker vector |
| `blocked` | `null` | required nonempty string | any valid marker vector |
| `done` | `null` | `null` | every marker checked |
| `cancelled` | `null` | required nonempty string | any valid marker vector |

Every native lifecycle or definition mutation compares an expected revision and
increments it by exactly one. Projection-only repair does not increment it.

Every current and prospective `in_progress` or `done` ticket requires all
direct dependencies to be authoritatively `done`. Entering either status
requires dependencies to be done in both the baseline and final snapshots; a
different ticket entry in the same update cannot satisfy that gate. Update does
not use satisfaction to infer status.

### Transition mechanics

Every transition names its destination explicitly. A transition to
`in_progress` supplies `owner`; a transition to `blocked` or `cancelled`
supplies `status_reason`. Other destinations force both fields to their table
values. Reopen, abandonment, owner reassignment, and same-status reason
replacement require a nonempty `transition_note`; this note goes to the
journal, report, and audit commit, not `status_reason`.

For an `in_progress` ticket, require top-level `expected_owner` to match.
Marker-only updates, lifecycle transitions, or explicit owner reassignment may
proceed when no live `ticket-execute` journal exists. Any definition, body,
dependency, acceptance text, or extension edit must also set
`abandon_claim: true` and transition to `open`; it resets markers.

Any fingerprint-changing edit to `done` or `cancelled` must set `reopen: true`
and transition to `open` in the same entry. Extension-only changes may retain a
terminal status. Every transition to `open` resets all markers. A same-status
operation may only reassign an `in_progress` owner or replace a `blocked` or
`cancelled` reason. Other same-status requests are no-ops or invalid field
combinations. Any automatic reset from a definition edit, abandonment, or
reopen conflicts with `acceptance_markers` in the same entry.

### Acceptance evidence

Checking a criterion is an explicit lifecycle assertion that requires evidence
bound to the exact criterion text and current fingerprint. `ticket-execute`
produces and runs fresh evidence; this skill may adopt explicit
caller-supplied evidence but labels it `caller-supplied; not executed`.

Evidence records use this exact common schema; criterion indexes are
one-based:

```yaml
- criterion_index: 1
  criterion_text: "<exact current criterion text>"
  ticket_fingerprint: "sha256:<current ticket fingerprint>"
  observed_tree: "<full lowercase Git tree object id>"
  kind: "commit"
  ref: "<kind-specific reference>"
  result: "<nonempty observed result>"
```

`observed_tree` MUST equal the full output of `git rev-parse HEAD^{tree}` and
match the repository's object-ID length. For `kind: commit`, `ref` is a full
commit SHA reachable from `HEAD` and no extra key is allowed. For
`kind: artifact`, `ref` is a safe in-worktree file path and the record adds
exactly `expected_sha256: "sha256:<64-hex>"`, which MUST match current bytes.
For `kind: attestation`, `ref` is a durable reference and the record adds
exactly `actor: "<nonempty identity>"`. Reject unknown keys, duplicate
criterion indexes, zero-based/out-of-range indexes, text/fingerprint/tree
mismatches, unavailable refs, and evidence for an index that neither becomes
checked nor supports a `done` transition. The skill validates identity, shape,
and local availability, then labels the record `caller-supplied; not executed`.

Transitioning to `done` requires evidence for every criterion, including
markers already checked, and an `acceptance_markers` operation whose final
vector is all checked. The skill never obtains, executes, or endorses this
evidence. Unchecking requires an indexed reason but no completion evidence.

## Identity

For every identity payload in this skill, canonical JSON means RFC 8259 JSON
with object keys sorted by UTF-8 byte order at every depth, array order
preserved, strings encoded as UTF-8 without ASCII escaping, no insignificant
whitespace, and no trailing newline. Hash those exact bytes with SHA-256 and
prefix lowercase hex with `sha256:`.

Compute each `fingerprint` from this exact payload:

```json
{
  "body": "<exact rendered Markdown after frontmatter, with every acceptance marker normalized to [ ]>",
  "dependencies": ["TKT-000"],
  "estimate": "S",
  "id": "TKT-001",
  "labels": ["label"],
  "priority": "P1",
  "schema": "ticket-operations/ticket-definition",
  "schema_version": 1,
  "severity": "major",
  "source": {
    "fingerprint": "sha256:<hex>",
    "identifier": "<source identifier>",
    "kind": "file",
    "refs": ["<source ref>"]
  },
  "title": "<title>",
  "type": "fix"
}
```

`body` begins at the rendered H1 and ends with exactly one LF. Normalize only
acceptance marker bytes; preserve every other body byte. Exclude `ticket_set`,
the stored `fingerprint`, lifecycle fields, and extensions.

Compute `ticket_set` from this exact payload:

```json
{
  "accounting": [
    {
      "final_ids": ["TKT-001"],
      "outcome": "ticketed(TKT-001)",
      "source_key": "SRC-001",
      "source_refs": ["<source ref>"]
    }
  ],
  "contract_revision": "ticket-create/v1",
  "parameters": {
    "granularity": "split-composites",
    "id_prefix": "TKT",
    "min_severity": null
  },
  "source": {
    "fingerprint": "sha256:<hex>",
    "records": [
      {"identifier": "<identifier>", "normalized_text": "<text>"}
    ]
  },
  "template_sha256": "sha256:<hash of exact template bytes as read>",
  "tickets": [
    {"fingerprint": "sha256:<hex>", "id": "TKT-001"}
  ]
}
```

The `contract_revision` string is a frozen hash input, not a name to update
when this skill is renamed. Changing it would give every set a different
lineage than the one its existing tickets carry.

Use JSON `null` when `{min_severity}` is omitted. Accounting and tickets retain
their documented order. Compute `ticket_set` once at creation. Thereafter it is
an opaque, stable lineage identifier: definition updates change affected ticket
fingerprints and projections but never recompute `ticket_set`,
`source_fingerprint`, source records, template identity, or creation
accounting. After the first definition edit, `ticket_set` remains lineage
rather than a digest of current definitions; validate agreement, not a creation
preimage that the set does not retain.

Any change to a definition-owned frontmatter field, dependency, criterion text,
or body byte recomputes that ticket's fingerprint by this algorithm. Lifecycle
and extension changes preserve the fingerprint.
