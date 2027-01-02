# Events and report

Read this file before the first reply. It defines the events and the sections of every reply.

## Events

The skill emits structured events in a dedicated `### Events` section of the reply. Events are JSON Lines (one JSON object per line) so external tooling can grep the section and compute cost on the fly without re-parsing the markdown report. Schema:

```json
{ "ts": "2026-05-17T01:30:00Z", "type": "<event_type>", "payload": { ... } }
```

| Type | Payload fields | Emitted when |
|---|---|---|
| `swarm.gate_decided` | `verdict`, `triggers_fired`, `pattern` | After the Swarm Gate runs |
| `swarm.mode_resolved` | `mode`, `source` (`invocation` / `parameter` / `context`), `cue` (the row that fired, or `null` when the invocation named the mode) | After `{mode}` resolves and passes its enum check, before any other resolution |
| `swarm.topology_previewed` | `topology`, `format`, `slot_count` (of the drawn plan, which is the approved size when the cost gate resized the swarm), `round` (`plan` only; omitted in every other mode) | Once per drawn plan, so once per `plan` round. `both` emits one event rather than one per block, and a closing reply that restates an already-drawn diagram emits none |
| `swarm.design_settled` | `mode`, `rounds` (always `1` under `interactive`), `decision` (`approved` / `declined` under `interactive`; `verified` / `declined` / `plan-cap-hit` under `plan`) | When the user settles the design under `interactive` or `plan`, however it ends |
| `swarm.dispatched` | `num_agents`, `parallel_agents`, `topology`, `model_mix`, `selection_modes`, `peer_review` | After `worktree-task` is launched |
| `swarm.stage_started` | `kind` (`wave` / `stage`), `index`, `slots` (the global slot range it owns), `base_branch` | Before each wave or stage launches under `staged` / `pipeline` |
| `member.started` | `slot`, `model`, `worktree_path` | When a member begins |
| `member.progress` | `slot`, `last_activity_ms` | Heartbeat (per `worktree-task`'s reporting cadence) |
| `member.completed` | `slot`, `status`, `test_exit`, `diff_lines` | When a member terminates (success / failed / incomplete) |
| `member.replaced` | `slot`, `reason`, `replacement_model` | When a hung member is killed and respawned |
| `swarm.collapsed` | `survivors`, `min_overlap` (lowest pairwise share of changed lines) | After the floor check, when the Collapse Check finds near-identical diffs |
| `review.completed` | `slot`, `round`, `ballots` (the slots voted for; empty on abstention) | Once per reviewer per ballot round under `{peer_review} = true` |
| `selection.completed` | `mode`, `result`, `rationale` | Once per resolved entry in `{selection_modes}` |
| `swarm.done` | `successes`, `failures`, `replacements`, `wall_clock_s`, `floor_met`, `outcome` (`completed` / `declined` / `plan-cap-hit` / `validation-error`) | At end of run, including one that stopped before dispatch — every run past the gate emits exactly one, with zero counts and `floor_met=false` when no member ever started |

Events MUST appear in chronological order. Do NOT inline events outside the dedicated section. A run that spans several replies closes each one with its own `### Events` section carrying the events that fired since the previous reply, so no event is ever held back waiting for a reply that may never come.

## Output Format

Reply with the following named sections, in this order. Omit sections whose body is legitimately empty.

A mode that pauses splits the report across replies. Each reply that asks the user something carries the pre-dispatch sections — through `### Topology Preview` under `interactive`, through `### Plan Revision` under `plan` — and then its own `### Events` section; the reply that follows the user's answer resumes the order. Every reply carries an `### Events` section holding whatever fired since the previous one, in its usual place in the order, so a paused or abandoned run never strands an event.

A run that stops before dispatch — `declined`, `plan-cap-hit`, or a validation failure — closes with the pre-dispatch sections it reached plus `### Events`, and renders none of `### Per-Member Report`, `### Aggregation`, `### Recommendation`, or `### Handoff`, which all describe a run that happened.

### Swarm Decision

- `Verdict`: `swarm` or `single-agent`.
- `Triggers fired`: `T1`-`T6` IDs.
- `Pattern`: preset name or `none`.
- `Rationale`: one sentence tying verdict to triggers.

If `Verdict = single-agent`, stop here.

### Validation Error

Present this section when validation fails before dispatch, in place of `### Swarm Plan` and everything after it except `### Events`, which still closes the reply. Name the rule that failed, the values that violated it, and the smallest change that would satisfy it. No worktree exists, so there is nothing to clean up. A `plan` round that fails validation reports it under `### Plan Revision` instead and asks again.

### Swarm Plan

- `mode`: resolved value and its source, plus the cue that fired when context decided it. Add the round number and `{max_iterations}` under `plan`.
- `num_agents` / `parallel_agents`: e.g., `8 (parallel: 4)`.
- `topology`: value plus the resolved layout — partitions, waves, or stages with their base branches.
- `model_mix`: shape and resolved per-slot assignment.
- `selection_modes`: resolved list; skipped modes with reasons.
- `peer_review`: value.
- `min_successes`: floor.
- `relaunch_on_hang_after`: duration.
- `replacement_policy`: value.
- `cost_cap`: value or `unset`. Include the projection (and any user-approved downsize) when set.

### Topology Preview

Present this section whenever the resolved `{mode}` draws the topology — every mode except `default` — and render it before dispatch. One fenced ` ```mermaid ` block by default, a fenced plain block for `ascii`, or both for `both`, following the templates in the Topology Preview section. Under `interactive`, the go/no-go question follows this section in the same reply, ahead of `### Events`.

### Plan Revision

Present this section only under `{mode} = plan`, once per round, after the diagram:

- `Round`: `<n>` of `{max_iterations}`.
- `Changed`: what moved since the previous round, or `initial design` on round 1. Name any value the round proposed rather than took from the invocation, and any revision that failed validation, with the rule it broke.
- `Open decisions`: the design choices worth the user's attention now, each with the parameter it would change.
- `Next`: ask the user to verify the design as drawn, revise it, or stop — verifying dispatches it, stopping ends the run as `declined`. On the final round, say that revising instead of verifying ends the run as `plan-cap-hit`.

### Per-Member Report

Defer to `worktree-task`'s Worktree Results section verbatim; do not duplicate the schema. Group the member blocks by partition, wave, or stage when the resolved `{topology}` is not `parallel`.

### Aggregation

One block per resolved entry in `{selection_modes}`, in the order listed:

#### `<mode>`

- `Outcome`: chosen branch, synthesized artifact path, `under-floor`, `no-consensus`, or `skipped: <reason>`. Under `partitioned`, list the per-partition outcomes first, then the global one.
- `Rationale`: one line tying the outcome to the mode's rule. For `vote` under `{peer_review} = true`, add the tally and the number of abstentions.

### Events

Fenced JSON Lines block in chronological order:

```jsonl
{"ts": "...", "type": "swarm.gate_decided", "payload": {...}}
{"ts": "...", "type": "swarm.mode_resolved", "payload": {...}}
{"ts": "...", "type": "swarm.dispatched", "payload": {...}}
...
{"ts": "...", "type": "swarm.done", "payload": {...}}
```

### Recommendation

- `Action`: one of `merge <branch>`, `apply synthesized artifact`, `await user pick`, `retry single-agent`, or `widen swarm`.
- `Mode convergence`: which selection modes agreed on which outcome (e.g., `auto-best and vote both pick member 3; synthesize emitted a separate artifact; manual defers`).
- `Confidence`: `high` / `medium` / `low` with a one-line reason.
- `Collapse`: present only when the swarm collapsed; the lowest pairwise overlap, then either the single-agent suggestion or the agreement it confirms.

### Handoff

- `Merge`: hand the chosen branch (if any) back to `worktree-task`'s merge prompt; do not merge inline.
- `Cleanup`: ask the user which non-winning worktrees to delete; leave them in place by default.
