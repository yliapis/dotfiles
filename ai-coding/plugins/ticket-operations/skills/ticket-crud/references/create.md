# Create operation

Read this file for `{operation}=create`. In this file, "the template" is the file that `{ticket_template}` names.

## Canonical Source

This section governs the create operation.

1. Decode UTF-8; remove one BOM; normalize CRLF/CR to LF, Unicode to NFC, and
   exactly one final newline. Invalid UTF-8 aborts.
2. Identify in-workspace files by workspace-relative POSIX path and outside
   files by normalized absolute path.
3. For a directory, recursively collect regular `*.md` files without following
   symlinks and sort identifiers by unsigned UTF-8 byte order.
4. For chat, use the nearest unambiguous preceding matching block and identify
   it as `chat:sha256:<first-12-hex>` of the normalized text bytes. For inline
   input, use `inline:sha256:<first-12-hex>` by the same rule.
5. Obtain the source fingerprint by hashing this exact canonical JSON shape:

   ```json
   {
     "records": [
       {"identifier": "<identifier>", "normalized_text": "<text>"}
     ],
     "schema": "ticket-operations/source-snapshot",
     "schema_version": 1
   }
   ```

   Records remain in canonical source order.
6. Derive `<source-slug>` from the basename or first five source words:
   NFKD-normalize, remove combining marks, tokenize maximal ASCII
   `[A-Za-z0-9]+` runs, lowercase, join with `-`, and use `source` when empty.

Read the live source once. Extraction, evidence, identity, and rendering all use
that captured snapshot.

## Transformation

### Extract

Walk canonical documents and lines in order. Assign source keys `SRC-001`,
`SRC-002`, ... before any transformation. Extract the first matching form:

1. critique findings shaped as `- **<criterion>** @ <location>` plus indented
   `Evidence`, `Rationale`, `Context`, `Why`, `Where`, `Done-when`,
   `Depends on`, `Severity`, `Type`, and `Estimate` fields;
2. Markdown checkbox items and their indented fields (`[x]` is
   `already-done`);
3. numbered action items;
4. bullets under `Recommendations`, `Action Items`, `Actions`, `Findings`,
   `Next Steps`, or `Tasks`; or
5. imperative sentences beginning with `add`, `create`, `document`, `ensure`,
   `fix`, `implement`, `improve`, `introduce`, `prevent`, `remove`, `replace`,
   `refactor`, `test`, `update`, or `validate`.

Capture source refs as `<identifier>:<start-line>-<end-line>`. Unmatched prose
is context, not a fabricated item. Normalize severity aliases:
`blocker/high/medium/low` map to `critical/major/minor/nit`; absent or unknown
severity is `unclassified`. Resolve severity from an explicit item field or
label first, then the nearest containing heading whose complete trimmed,
case-insensitive text is `Critical`, `Major`, `Minor`, or `Nit`.

An item's source statement is its first physical item line after removing the
list/checkbox/number marker and Markdown emphasis around a finding label.
Recognize inline named fields only after a literal `; ` followed by one of the
field names listed in extraction and `:`. Remove that delimiter and all
recognized inline fields from the statement; parse their values as if they
were indented fields. Collapse all statement whitespace to one ASCII space and
trim it. A root source ref spans the item line through its last indented child.

### Merge, split, group, and filter

Apply in this order:

1. Merge exact duplicates with equal case-folded, whitespace-collapsed concern
   and sorted explicit locations. Preserve first wording; concatenate distinct
   explicit evidence, acceptance criteria, and refs in source order; preserve
   the primary's other fields; keep the highest severity.
2. Under `split-composites` or `theme-grouped`, split only explicit independent
   child bullets, numbered child actions, or semicolon-separated action clauses
   that each carry their own location or acceptance criterion. Never split a
   bare conjunction by semantic guess. A fragment takes its statement, title,
   inline/child scope, and inline/child acceptance from that child or clause.
   It inherits the merged candidate's severity, context, out-of-scope text,
   dependencies, distinct explicit evidence, and complete ordered source-ref
   union. Its evidence starts with its exact fragment statement, followed by
   inherited distinct evidence in source order. When a fragment omits scope or
   acceptance, inherit the primary candidate's value before using a fallback.
3. Under `theme-grouped`, merge only candidates with equal normalized criterion
   and complete sorted location list. Sharing a file or severity is
   insufficient.
4. Filter classified candidates below `{min_severity}`; retain
   `unclassified`.
5. Order by severity (`critical`, `major`, `minor`, `nit`, `unclassified`),
   source-file order, start line, fragment index, then normalized title bytes.
   Assign IDs in that order.

Every source key receives exactly one accounting outcome. Counts are over source
keys, not generated fragments. When a source key merges into a surviving
candidate that later splits, its `merged-into(<ids>)` outcome contains every
ordered final ID descending from that candidate; the surviving primary source
key is `split-into(<ids>)`. Never collapse that merged source to an arbitrary
single fragment.

Serialize outcomes exactly as `ticketed(TKT-001)`,
`split-into(TKT-001,TKT-002)`, `merged-into(TKT-001,TKT-002)`,
`filtered(below-min-severity:<value>)`, or `already-done`, with final IDs in
ticket order and no spaces inside parentheses.

## Field Derivation

- `title` — for a critique finding, the exact criterion label; otherwise the
  source statement through its first `.`, `?`, or `!` sentence boundary.
  Preserve wording. Truncate beyond 72 code points at the last whitespace by
  code point 69 and append `...`.
- `summary` — normalized source statement followed by each distinct explicit
  `Why` or `Rationale` value in source order, joined with `; `. Do not
  paraphrase.
- `context` — non-severity containing heading texts followed by explicit
  `Context` values, each whitespace-collapsed and joined with `; ` in source
  order; fallback `No additional context was supplied.`
- `evidence` — each distinct explicit `Evidence` value with its originating
  root source ref; when absent, the exact source statement with that ref.
  Preserve source order.
- `scope` — explicit finding location, then each `Where` value split on literal
  commas, then backticked paths/symbols in the statement, trimmed and
  deduplicated in source order; fallback `Not specified in source.`
- `acceptance_criteria` — one value per explicit `Done-when` or acceptance
  child in source order, whitespace-collapsed; fallback
  `Source requirement is satisfied: "<title>".`
- `out_of_scope` — explicit value; fallback
  `Changes outside the listed scope and acceptance criteria.`
- `type` — explicit valid Conventional Commits type, otherwise first matching
  rule: word `revert` -> `revert`; every concrete location is under `docs/` or
  ends `.md|.rst|.adoc` -> `docs`; a location is under `.github/workflows/`,
  `.circleci/`, or `ci/` -> `ci`; a location basename is `package.json`,
  `Cargo.toml`, `go.mod`, `pyproject.toml`, `Makefile`, or ends `.lock` ->
  `build`; a location contains `/test/` or `/tests/`, or its basename contains
  `.test.`, `.spec.`, or `_test.`, or text contains `test|coverage` -> `test`;
  text contains `performance|latency|throughput|optimize` -> `perf`;
  text contains `formatting-only|style-only|whitespace|lint-only` -> `style`;
  text contains `refactor|restructure|rename|move` -> `refactor`; text contains
  `fix|bug|broken|error|failure|incorrect|regression` -> `fix`; the first word
  is `add|create|implement|introduce|support` -> `feat`; otherwise `chore`.
  Text words are lowercase maximal ASCII alphanumeric runs.
- `priority` — `critical=P0`, `major=P1`, `minor=P2`, `nit=P3`,
  `unclassified=P2`.
- `labels` — sorted unique lowercase ASCII slugs from explicit labels,
  criterion, first path segment, and source slug. Form each slug from maximal
  ASCII alphanumeric runs after NFKD folding and combining-mark removal,
  joined with `-`; drop empty slugs.
- `estimate` — explicit `XS|S|M|L|XL`, else `XS` without a concrete location,
  `S` for one location, `M` for two or three in one module, `L` for more or
  cross-module work, and `XL` only for an explicit architecture/migration.
- `dependencies` — explicit same-set dependencies only. Resolve exact source
  key, final ID, or unique full title. Unresolved, self, or cyclic dependencies
  abort; never infer dependencies.
- `open_questions` — emit applicable notes in this exact order:
  `Severity is unclassified; assign a severity before prioritization.`,
  `Scope location is unspecified; identify the path, symbol, or module.`,
  `Acceptance criteria were not supplied; review the generated fallback.`,
  `Composite scope was ambiguous; the item was retained as one ticket.` Use
  the first three exactly when their corresponding fallback is used. Use the
  fourth only when source text contains ASCII case-insensitive whole phrase
  `and also` but does not meet the explicit split rule. Use `_None._` when none
  applies.

Filenames are `<id>-<first-six-title-words>.md` using lowercase ASCII
kebab-case. Words are maximal ASCII alphanumeric runs after NFKD folding and
combining-mark removal. Use `ticket` when empty. A duplicate filename aborts.

## Template Contract

Read the template at invocation. Remove only its template-metadata frontmatter
and immediately following comment beginning `TEMPLATE FILE`. The rendered
template MUST contain `{ticket_frontmatter}` exactly once; for compatibility, a
custom legacy template that omits it receives the generated frontmatter before
its first body line.

Recognized tokens:

- generated block: `{ticket_frontmatter}`;
- scalars: `{ticket_id}`, `{title}`, `{type}`, `{severity}`, `{priority}`,
  `{labels}`, `{estimate}`, `{source}`, `{source_ref}`, `{out_of_scope}`;
- paragraphs: `{summary}`, `{context}`;
- blocks: `{evidence}`, `{scope}`, `{acceptance_criteria}`, `{dependencies}`,
  `{open_questions}`;
- aliases: `{where}` for `{scope}`, `{done_when}` for
  `{acceptance_criteria}`.

`{ticket_frontmatter}` renders exactly this shape and field order. Encode every
string with JSON double-quoted string syntax (valid YAML); render arrays as
`[]` when empty or one `  - <encoded-string>` line per value:

```yaml
---
schema: "ticket-operations/ticket"
schema_version: 1
ticket_set: "sha256:<hex>"
id: "TKT-001"
fingerprint: "sha256:<hex>"
title: "<title>"
status: "open"
status_reason: null
owner: null
revision: 1
type: "fix"
severity: "major"
priority: "P1"
estimate: "S"
labels:
  - "<label>"
source:
  kind: "inline"
  identifier: "<identifier>"
  fingerprint: "sha256:<hex>"
  refs:
    - "<source ref>"
dependencies: []
extensions: {}
---
```

The token value has no trailing LF; the template supplies line endings around
it. Render Markdown values as follows after collapsing internal line breaks and
whitespace to one ASCII space:

- `{evidence}`: one `- <evidence> (<source-ref>)` line per distinct evidence
  value, preserving source order and its originating ref;
- `{scope}`: one `- <scope-value>` line per value;
- `{acceptance_criteria}`: one `- [ ] <criterion>` line per value;
- `{dependencies}`: one `- <ticket-id>` line per ID, or `None.` when empty;
- `{open_questions}`: one `- <fixed-note>` line per note, or `_None._`;
- `{labels}`: labels joined with `, `; `{source_ref}`: the first source ref;
- paragraph/scalar tokens: the normalized scalar value without added quoting.

Do not otherwise escape or reflow Markdown-token punctuation. Render UTF-8 with
LF line endings and exactly one final LF.

Protect `{{name}}` as a literal brace escape before token discovery. Discover
template token occurrences before substitution and never rescan inserted source
text. Unknown tokens, missing values, malformed YAML, duplicate keys, invalid
fields, unresolved template occurrences, or missing required sections abort.

Required body sections are `Summary`, `Context and Evidence`, `Scope` with
`In Scope` and `Out of Scope`, `Acceptance Criteria`, `Dependencies`, and
`Open Questions`.

## Existing Sets and Publication

This section governs the create operation. Inspect the complete expected set
before writing:

- Missing destination: publish there.
- `{on_existing}=error`: any existing destination aborts.
- `{on_existing}=reuse`: require a managed set with matching `ticket_set`;
  validate schemas, expected files, immutable fields, fingerprints, and
  projection. Compare definitions while normalizing lifecycle fields and
  acceptance markers.
  Return `unchanged` when exact or `existing-preserved` when only lifecycle
  state differs. When current definitions differ but the set is internally
  self-consistent, has unchanged lineage/membership/provenance, and every
  current fingerprint and projection validates, return `existing-diverged`
  without writing. Worklist-only drift or inconsistent definition drift aborts
  without repair. Never try to reproduce `ticket_set` from current definitions.
- `{on_existing}=new-set`: use
  `<output-dir>-<first-12-ticket-set-hex>`. Reuse an identical managed target;
  otherwise abort on collision. Never append a numeric suffix.

After approval, acquire an exclusive sibling lock, write the validated set to a
fingerprint-named sibling staging directory, revalidate staged bytes, recheck
destination absence, and atomically rename without replacement. Cleanup may
remove only invocation-owned lock, staging, and empty parent paths.
