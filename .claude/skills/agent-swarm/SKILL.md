---
name: agent-swarm
description: Orchestrate parallel agent fan-out (best-of-N) for AI coding tasks — gate the swarm-vs-single decision, size the swarm, shape it with a topology (parallel / partitioned / staged / pipeline), draw that topology as a mermaid diagram and confirm or iterate on it with the user when the interaction mode calls for it (default / preview / interactive / plan), pick a model-mix shape (broadcast / per-agent / per-partition), dispatch siblings through worktree-task, watchdog hangs with a 5-minute default and explicit replacement policy, and aggregate by running every requested selection mode in parallel (manual, auto-best, synthesize, vote, hybrid, tournament, consensus) over the surviving members. Use when the user asks for an agent swarm, agent fan-out, best-of-N, parallel agent runs, swarm orchestration, swarm topology, staged or pipelined agents, planning or previewing the swarm shape, worktree fan-out, multiple plausible approaches, or independent exploration that adds signal.
argument-hint: "[num_agents] [topology] [mode] [preview_swarm_topology] [max_iterations] [parallel_agents] [model_mix] [num_partitions] [selection_modes] [peer_review] [test_command] [aggregator] [min_successes] [relaunch_on_hang_after] [replacement_policy] [cost_cap] [pattern]"
arguments: [num_agents, topology, mode, preview_swarm_topology, max_iterations, parallel_agents, model_mix, num_partitions, selection_modes, peer_review, test_command, aggregator, min_successes, relaunch_on_hang_after, replacement_policy, cost_cap, pattern]
license: MIT
---

# Agent Swarm

## Task

Decide whether a coding task needs parallel agents. If it does, do these tasks:

1. Design the swarm: size, topology, concurrency, model mix, replacement policy, and selection modes.
2. Settle the design with the user to the depth that `{mode}` sets.
3. Dispatch the members through `worktree-task`, and stop members that hang.
4. Run every requested selection mode in parallel on the surviving members.

This skill is the policy layer above the `worktree-task` skill. It owns the swarm-vs-single decision, sizing, topology, model mix, interaction mode, replacement policy, watchdog, aggregation, and events. `worktree-task` owns the worktree mechanics. Do not implement them here.

## Parameters

- `{num_agents}` (aliases: `{n}`, `{num}`) — total agents to spawn; required; integer `>= 2`. A "swarm" of `1` is a single agent; refuse and recommend a direct `worktree-task` invocation instead.
- `{topology}` — how the `{num_agents}` members are arranged: `parallel` (one wave of independent members), `partitioned` (groups that share a model slice and get their own selection pass), `staged` (sequential waves, each informed by the previous one), or `pipeline` (a chain of single-member stages, each forking from its predecessor's branch); optional, default: `parallel`. For the dispatch, validation, and selection rules, see [references/topologies.md](references/topologies.md).
- `{mode}` — how far the user is involved in settling the design: `default` (state the plan in text and dispatch), `preview` (also draw the topology), `interactive` (also take one go/no-go before dispatch), or `plan` (iterate on the design with the user until they verify it). Optional; resolved from context per [references/interaction-modes.md](references/interaction-modes.md), falling back to `default`. Distinct from the `{merge_mode} = interactive` this skill hands to `worktree-task`: that one governs the child's merge prompt, this one governs whether the swarm asks the user anything.
- `{preview_swarm_topology}` — how the topology is drawn when the resolved `{mode}` draws it: `mermaid` (default — one fenced ` ```mermaid ` block), `ascii`, or `both`. Format only; `{mode}` alone decides whether a diagram appears, so suppressing the visualization is `{mode} = default` rather than a value here. Naming it without naming `{mode}` resolves `{mode} = preview`, since asking for a format is asking for a drawing; naming it alongside `{mode} = default` is a validation error.
- `{max_iterations}` — hard cap on `plan` rounds; optional, default `10`, integer `>= 1`. Naming it without naming `{mode}` resolves `{mode} = plan`, since asking for a round cap is asking for the loop; naming it alongside any other mode is a validation error. Reaching the cap halts with `plan-cap-hit` and dispatches nothing.
- `{parallel_agents}` (aliases: `{p}`, `{parallel}`) — concurrency cap on members running simultaneously; optional, default: `{num_agents}` (full parallelism). MUST be an integer in `1..{num_agents}`. Maps to worktree-task's `{concurrency}` at dispatch; the total member count `{num_agents}` maps to its `{parallelism}`. Under `{topology} = staged` the cap applies within a wave; under `{topology} = pipeline` it resolves to `1`, and an invocation that names it with a value above `1` is a validation error.
- `{model_mix}` — model-assignment shape: `broadcast` (one model to all), `per-agent` (list of length `{num_agents}`), or `per-partition` (list of length `{num_partitions}` broadcast across contiguous slices); optional, default: `broadcast` with the parent agent's model.
- `{num_partitions}` — contiguous grouping of member slots, serving both per-partition model assignment and the `partitioned` / `staged` topologies from one value; optional with default `{num_agents}` when only `{model_mix} = per-partition` needs it, required with no default when `{topology}` is `partitioned` or `staged` (then MUST be an integer in `2..{num_agents}`). MUST divide `{num_agents}` evenly.
- `{selection_modes}` — list (any subset) of: `manual`, `auto-best`, `synthesize`, `vote`, `hybrid`, `tournament`, `consensus`. Every listed mode runs in parallel over the surviving members and produces its own outcome block; optional, default: `auto` (every mode whose prerequisites are met given the other parameters and whose rule the resolved `{topology}` supports; skipped modes are listed in the report with the missing prerequisite or the topology reason).
- `{peer_review}` — `true` | `false`; optional, default: `false`. When `true`, `vote` picks its winner by peer ballot instead of output equivalence: the surviving members review each other's diffs (see Peer Review in [references/selection.md](references/selection.md)). The ballot costs extra agent runs, which the cost projection counts. `true` is a validation error when the resolved `{selection_modes}` omits `vote` (including a list a `{pattern}` supplied), when `{topology} = pipeline`, or when `{num_agents} < 3`.
- `{test_command}` — shell verifier each member runs in its worktree; required when any of `auto-best`, `vote` (unless `{peer_review} = true`), `hybrid`, `tournament` is in `{selection_modes}`.
- `{aggregator}` — prompt or shell command that produces a merged artifact from candidates; required when `synthesize` or `hybrid` is in `{selection_modes}`.
- `{min_successes}` — minimum members reaching `success` before aggregation runs; optional, default: `ceil({num_agents} / 2)`, or `1` under `{topology} = pipeline` where stages are cumulative rather than independent. If unmet after replacements terminate, every selection mode reports `under-floor` and no winner is auto-selected.
- `{relaunch_on_hang_after}` — wall-clock duration after which a silent member is force-aborted; optional, default: `5m`. Replacement happens per `{replacement_policy}`.
- `{replacement_policy}` — `off` | `replace-up-to-n` | `replace-up-to-budget`; optional, default: `off`. Controls whether killed members are respawned; replacements never recurse.
- `{cost_cap}` — soft cap on projected token spend or wall-clock seconds across the swarm; optional. When set, the workflow projects cost before dispatch; if projected exceeds the cap, the skill proposes a smaller `{num_agents}` and waits for user approval (does NOT silently shrink).
- `{pattern}` — optional preset shortcut; one of: `sanity`, `diversity`, `consensus`, `synthesize`, `tournament`, `refine`. When set, the preset supplies defaults for `{num_agents}`, `{topology}`, `{model_mix}`, and `{selection_modes}` from the Pattern Catalog. User-set parameters always override preset defaults.

## Success Criteria

- [ ] Before any worktree is created, the response records the swarm-gate verdict, the trigger ID(s) that fired, and (when `{pattern}` is used) the preset chosen.
- [ ] Parameters are validated before dispatch: `{num_agents} >= 2`, `{parallel_agents} <= {num_agents}`, `{topology}` is one of the four catalog values, `{num_partitions}` is present and in `2..{num_agents}` when `{topology}` is `partitioned` or `staged`, `{model_mix}` shape matches `{num_agents}` / `{num_partitions}`, `{num_partitions}` divides `{num_agents}` evenly, and required parameters for each entry in `{selection_modes}` are present.
- [ ] The dispatch shape matches the resolved `{topology}`: one `worktree-task` invocation for `parallel` and `partitioned`, one per wave for `staged`, one per stage for `pipeline` with each stage forking from its predecessor's branch.
- [ ] Selection modes that the resolved `{topology}` cannot support report `skipped: <reason>` in the Aggregation section instead of running.
- [ ] The resolved `{mode}`, its source, and — when context decided it — the cue that fired are recorded in the Swarm Plan before any worktree is created.
- [ ] The resolved `{mode}` gets the behavior its row in Interaction Modes specifies: `default` draws nothing and asks nothing, `preview` draws and dispatches, `interactive` draws and takes one go/no-go, `plan` iterates until the user verifies the design.
- [ ] Under `interactive` and `plan`, the plan the user answers for is the one that dispatches, and a decline or a `plan-cap-hit` creates no worktree at all.
- [ ] Worktree creation, branch naming, agent dispatch, and per-worktree diff capture are delegated to `worktree-task`; this skill emits no `git worktree` calls.
- [ ] When `{cost_cap}` is set, a cost projection is run before dispatch; if `projected > {cost_cap}`, the skill proposes a smaller `{num_agents}` and waits for user approval.
- [ ] When `{relaunch_on_hang_after}` expires for a member, that member is force-aborted; replacement happens iff `{replacement_policy}` allows; replacements never recurse.
- [ ] When `successes < {min_successes}` after the run terminates (including replacements), every selection mode reports `under-floor`; no winner is auto-selected.
- [ ] Every entry in the resolved `{selection_modes}` either runs over the surviving members or reports `skipped: <reason>`, and each produces its own outcome block in the Aggregation section.
- [ ] When `{peer_review} = true`, `vote` reports the ballot tally and abstentions, and no reviewer was shown its own diff or any candidate's slot or model.
- [ ] When the surviving members' diffs are near-identical per the Collapse Check, the Recommendation section says so; the check changes no selection outcome.
- [ ] Structured JSON Lines events are emitted in the dedicated `### Events` section of every reply, in chronological order, covering the swarm-gate verdict, the resolved mode, any design the user settled, dispatch, member lifecycle, replacements, per-mode selection results, and run completion.
- [ ] At most one worktree branch is merged back per invocation, regardless of how many selection modes converged on the same winner.

## Guardrails

- MUST run the Swarm Gate before any side effect. At least one trigger MUST fire AND its identifier MUST appear in the response; otherwise abort and recommend a single agent.
- MUST compose with `worktree-task` for every worktree side effect (create, run, diff, merge prompt). MUST NOT re-specify or re-implement worktree mechanics.
- MUST validate parameters before dispatch; fail fast with no filesystem side effects on validation failure.
- MUST keep each member isolated to its assigned worktree; members MUST NOT read, write, or run commands against the calling worktree or any sibling worktree. Upstream context under `staged` / `pipeline`, and candidate diffs under `{peer_review}`, reach an agent as text in its task, never as filesystem access to another member's worktree.
- MUST NOT nest a topology: members never spawn members, so hierarchical, recursive, and dynamically-grown shapes stay out of the catalog. `staged` and `pipeline` order the swarm's own slots; they do not create new ones.
- MUST let `{mode}` alone decide whether the run pauses. Drawing the topology never pauses anything on its own — `preview` draws and dispatches — and no mode's pause stands in for the `{cost_cap}` projection.
- MUST NOT dispatch a plan the user has not seen under `interactive` and `plan`: every revision is re-rendered before it can be approved, and a decline or a `plan-cap-hit` ends the run with no worktree.
- MUST NOT ask anything under `default` or `preview` beyond the `{cost_cap}` approval, which belongs to the cost gate and fires in every mode. MUST NOT infer `interactive` or `plan` from a swarm being large, costly, or novel; only the cues in Interaction Modes resolve the mode.
- MUST treat `{relaunch_on_hang_after}` as a hard kill, not a polite request.
- MUST NOT chain replacements; a replaced member that itself hangs ends as `incomplete`.
- MUST NOT silently shrink `{num_agents}` to fit `{cost_cap}`; surface the proposed size and wait for the user's approval.
- MUST NOT recursively spawn swarms; every member runs as a single agent.
- MUST NOT merge more than one worktree branch per invocation, even when several selection modes converge on it.
- MUST emit events in chronological order in the dedicated `### Events` section of every reply, including the replies that pause for the user; MUST NOT inline events outside that section, and MUST NOT hold an event back for a later reply.
- Scope: orchestration policy (gate, sizing, topology, mix, interaction depth, dispatch shape, watchdog, aggregation, events). Out of scope: low-level worktree mechanics (delegated to `worktree-task`), pushing branches, opening PRs, cross-repo coordination, persistent scheduling.

## Swarm Gate

Run a swarm only when at least one trigger fires. Record the trigger ID(s) in the Swarm Decision section.

| ID | Trigger | When it fires |
|---|---|---|
| T1 | Multiple plausible approaches | Two or more designs are reasonable; the right one is non-obvious without trying both |
| T2 | High cost of being wrong | Irreversible changes, security-sensitive logic, public API design, expensive-to-detect failures |
| T3 | Open prompt or design space | Spec is loose; agents will reasonably interpret it differently and that variance is informative |
| T4 | Independent exploration adds signal | Disagreement detection, model-variance smoothing, or refactor-consensus is itself the goal |
| T5 | Cross-model comparison is the question | "Does Opus beat Sonnet on this task class?" or similar head-to-head |
| T6 | User explicitly requested fan-out | The user said "swarm", "best of N", "fan out", "parallel agents", or named the agent-swarm skill |

Counter-triggers (skip the swarm even if a trigger fires):

- Mechanically-correct task with one obvious shape (rename, format, scripted refactor).
- Token budget is the binding constraint and a single agent's quality is already adequate.
- The work depends on serial conversational context (interactive debugging, iterative log reading).

## Pattern Catalog

`{pattern}` is an optional shortcut that supplies defaults for `{num_agents}`, `{topology}`, `{model_mix}`, and `{selection_modes}`. User-set parameters always override the preset.

| Pattern | `{num_agents}` | `{topology}` | `{model_mix}` | `{selection_modes}` | When to use |
|---|---|---|---|---|---|
| `sanity` | 3 | `parallel` | `broadcast` | `[vote, manual]` | Cheap second-opinion check; surface obvious disagreement before committing |
| `diversity` | 6 | `parallel` | `per-partition` | `[manual, auto-best, synthesize]` | Open design space; want a comparable spread of styles |
| `consensus` | 5 | `parallel` | `broadcast` | `[vote, consensus]` | Verify a fragile fix is robust to seed and temperature noise |
| `synthesize` | 4 | `parallel` | `per-partition` | `[synthesize]` | Members explore complementary facets; merge into one artifact |
| `tournament` | 8 | `parallel` | `per-agent` | `[tournament, auto-best]` | Strong selection signal exists; want the best of several head-to-head |
| `refine` | 3 | `pipeline` | `broadcast` | `[auto-best, manual]` | One approach that rewards iteration; each stage sharpens the previous stage's branch |

## Sizing Heuristics

Pick `{num_agents}` from the lowest tier that still answers the trigger that fired.

| Tier | `{num_agents}` | Use for | Cost shape |
|---|---|---|---|
| Sanity | 2-3 | Disagreement detection, second opinion, A/B between two models | `~3×` single-agent cost |
| Diversity | 4-8 | Real best-of-N exploration; default range when a trigger fires | `~n×` cost; default range |
| Search | >8 | Only with `{cost_cap}` justification recorded in the response | Cost grows linearly; aggregation difficulty grows super-linearly |

Doubling the swarm rarely doubles the signal. Prefer raising selection rigor over raising `{num_agents}`.

## References

The detailed rules are in `references/`. They are part of this skill, and every MUST in them applies. Before you do a step that uses a file, read the complete file. Do not work from memory. If a file is missing or you cannot read it, stop before you create a worktree.

| File | Sections | Read it |
|---|---|---|
| [references/report.md](references/report.md) | Events, Output Format | always, before the first reply |
| [references/interaction-modes.md](references/interaction-modes.md) | Interaction Modes, Resolving the mode, The `plan` loop | always, at step 2 |
| [references/topologies.md](references/topologies.md) | Topology Catalog, Dispatch shape, Validation, Selection compatibility, Upstream context | always, before step 4 |
| [references/selection.md](references/selection.md) | Selection Modes, Peer Review, Collapse Check | always, before step 4 |
| [references/models-and-cost.md](references/models-and-cost.md) | Model-Mix Strategies, Replacement Policy, Cost Cap and Projection | always, before step 5 |
| [references/topology-preview.md](references/topology-preview.md) | Topology Preview and its templates | at step 7, when `{mode}` is not `default` |

## Workflow

1. **Swarm gate.** Compare the task with the Swarm Gate table and the counter-triggers. Emit `swarm.gate_decided`. If no trigger fires, or a counter-trigger applies, recommend a single agent and stop.
2. **Resolve `{mode}`.** If the invocation names a value, use it. If that value is unknown, reject it at this step. If the invocation names no value, use the cues in Interaction Modes, with `default` as the fallback. Emit `swarm.mode_resolved`.
3. **Apply the pattern.** If `{pattern}` is set, take the defaults for `{num_agents}`, `{topology}`, `{model_mix}`, and `{selection_modes}` from its Pattern Catalog row. Parameters that the user set override these defaults.
4. **Resolve `{selection_modes}`.** If the value is `auto`, include every mode that has its prerequisites and that the resolved `{topology}` supports. Every other catalog mode is a skipped mode. Record the reason for each skipped mode: the missing prerequisite, or the topology rule. The Aggregation section reports it.
5. **Validate the parameters.** Validate these items before any filesystem side effect:
   - the sizing, the mix shape, and the partition divisibility
   - the topology: its catalog value, its partition count where required, and `{parallel_agents}` under `pipeline`
   - the `{preview_swarm_topology}` value, and `{max_iterations}` as an integer `>= 1`
   - the pairing rule: no mode-specific knob with a mode that ignores it
   - the prerequisites of each selection mode, and the `{peer_review}` preconditions

   Step 2 already validated `{mode}`. If an item fails, render `### Validation Error` and close with `swarm.done` at `outcome=validation-error`. Inside a `plan` round, a failed revision costs one round and does not stop the run.
6. **Project the cost.** If `{cost_cap}` is set, project tokens from `{num_agents}`, or wall clock from the serial depth of the topology. If `projected > {cost_cap}`, propose the largest `{num_agents}` that fits. Then wait for the approval of the user.
7. **Draw and settle the design.** If the resolved `{mode}` is `default`, skip this step. Otherwise, render the plan from step 6 in `### Topology Preview` and emit `swarm.topology_previewed`. Then obey the row for the mode:
   - `preview`: continue to step 8.
   - `interactive`: ask for one go/no-go. Emit `swarm.design_settled`.
   - `plan`: run the loop from Interaction Modes. Before each new round renders, do steps 3 through 6 again, so that every derived value agrees with the current design. When the loop ends, emit `swarm.design_settled` with the round count.

   If the outcome is `declined` or `plan-cap-hit`, stop here. Create no worktree and emit no `swarm.dispatched`. In the last reply, show the last rendered diagram again and do not draw a new one. Close with `swarm.done` with that outcome, zero counts, and `floor_met=false`.
8. **Dispatch through `worktree-task`.** Obey the Dispatch shape table: one invocation for `parallel` and `partitioned`, one for each wave of `staged`, one for each stage of `pipeline`. Give every invocation these items:
   - the part of the resolved `{agent_model}` assignment that belongs to its slots
   - the verbatim `{task}`, plus the `## Upstream Context` block for `staged` waves and `pipeline` stages after the first
   - `{test_command}`, when it is set
   - `{merge_mode} = interactive`

   Emit `swarm.dispatched` once for the plan. Emit `swarm.stage_started` before each wave or stage.
9. **Watchdog.** Record the last activity of each member. Emit `member.started`, `member.progress`, and `member.completed` when they occur. If `{relaunch_on_hang_after}` expires for a member, force-abort it. If `{replacement_policy}` allows a replacement, respawn the member and emit `member.replaced`. Under `staged` and `pipeline`, start the next wave or stage only after the current one terminates, replacements included.
10. **Floor and collapse checks.** When all live members terminate, count the `success` results. If the count is less than `{min_successes}`, every selection mode reports `under-floor`. In that case, skip aggregation and emit `swarm.done` with `floor_met=false`. Otherwise, run the Collapse Check. If it finds a collapse, emit `swarm.collapsed`.
11. **Run all resolved selection modes in parallel.** Apply the rule of each mode to the surviving members. Each mode gives its own outcome block and emits `selection.completed`. Under `partitioned`, run each mode in every partition first, then globally on the partition outcomes. Under `{peer_review} = true`, `vote` runs its ballot from Peer Review and emits `review.completed` for each reviewer.
12. **Report and merge handoff.** Emit `swarm.done` at `outcome=completed`. Then render the Output Format, with that event last in `### Events`. Give the chosen branch, if there is one, to the merge prompt of `worktree-task`. Merge at most one branch for each invocation, even if several modes select it.
