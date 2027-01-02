# Topologies

Read this file to arrange, validate, and dispatch the members.

## Topology Catalog

Sizing picks how many members run; `{topology}` picks how they are arranged — what each member forks from, which members run together, and what flows between them.

| Topology | Shape | Members fork from | Flow between members | Effective concurrency |
|---|---|---|---|---|
| `parallel` (default) | one wave of `{num_agents}` independent members | `{base_branch}` | none | `{parallel_agents}` |
| `partitioned` | `{num_partitions}` groups of `{num_agents} / {num_partitions}` members; the grouping drives model assignment, report layout, and a per-group selection pass rather than scheduling | `{base_branch}` | none across groups; each group gets its own selection pass before the global one | `{parallel_agents}`, shared across groups |
| `staged` | `{num_partitions}` sequential waves of `{num_agents} / {num_partitions}` members | `{base_branch}` | wave `j + 1` receives wave `j`'s member summaries as upstream context | `min({parallel_agents}, wave size)`; waves never overlap |
| `pipeline` | a chain of `{num_agents}` single-member stages | stage `1` from `{base_branch}`; stage `i` from stage `i - 1`'s branch | stage `i` receives stage `i - 1`'s summary and builds on its branch | `1` |

Slots keep the numbering `1..{num_agents}` in dispatch order under every topology. Group `g` and wave `g` both own the contiguous slice of `{num_agents} / {num_partitions}` slots starting at `((g - 1) × {num_agents} / {num_partitions}) + 1`; stage `i` is slot `i`.

`pipeline` and `staged` spend the same tokens as `parallel` for the same `{num_agents}`, but their wall clock scales with the number of stages or waves. Keep chains short (2-4 stages); reach for `staged` when a second look at the problem is worth more than a second independent attempt.

### Dispatch shape

Every topology resolves to one or more `worktree-task` invocations, and the skill still emits no worktree mechanics of its own.

| Topology | worktree-task invocations | Per-invocation parameters |
|---|---|---|
| `parallel` | 1 | `{parallelism} = {num_agents}`, `{concurrency} = {parallel_agents}` |
| `partitioned` | 1 | `{parallelism} = {num_agents}`, `{concurrency} = {parallel_agents}`; `{num_partitions}` is forwarded only when `{model_mix} = per-partition`, since the grouping otherwise serves the swarm's own reporting and selection |
| `staged` | one per wave, in wave order | `{parallelism} = {num_agents} / {num_partitions}`, `{concurrency} = min({parallel_agents}, wave size)`, `{base_branch}` unchanged, `{worktree_name} = <slug>-w<j>`; `{num_partitions}` is never forwarded, because each wave's slots already carry their resolved models |
| `pipeline` | one per stage, in stage order | `{parallelism} = 1`, `{concurrency} = 1`, `{base_branch}` = previous stage's branch, `{worktree_name} = <slug>-s<i>` |

A wave or stage launches only after the previous one terminates. Under `pipeline`, a stage that ends non-`success` stops the chain: the stages never launched are recorded as `incomplete` and selection runs over the stages that did complete. Under `staged`, a wave in which every member ends non-`success` stops the run the same way. `{relaunch_on_hang_after}` and `{replacement_policy}` apply per member and resolve before its wave or stage counts as terminated.

Branch names stay unique because every wave and stage carries its own `{worktree_name}`. Any `-<i>` suffix the child adds is local to that invocation, so a global slot in wave `j` lands on `<slug>-w<j>-<local index>`, and a single-member wave or stage keeps the bare name. When those names are already taken, the child also inserts its `-r<k>` suffix, so later stages and the report use the branch names the child returns; the swarm's report and events keep the global slot number either way.

### Validation

- `{topology}` MUST be one of `parallel`, `partitioned`, `staged`, `pipeline`.
- `partitioned` and `staged` MUST carry an explicit `{num_partitions}` in `2..{num_agents}` that divides `{num_agents}` evenly.
- `pipeline` resolves `{parallel_agents}` to `1` when the invocation leaves it out; an invocation that names `{parallel_agents}` with a value above `1` is a validation error rather than a silent serialization. `staged` takes the same value without complaint: a cap wider than a wave simply never binds, the way `{parallel_agents} = {num_agents}` never binds under `parallel`, whereas a `pipeline` cap above `1` contradicts the topology itself.
- `{mode}` MUST be one of `default`, `preview`, `interactive`, `plan` — checked at resolution (Workflow step 2), before any event announces it — and `{preview_swarm_topology}` MUST be one of `mermaid`, `ascii`, `both`.
- A knob only one mode uses MUST NOT be named alongside a mode that ignores it: `{max_iterations}` outside `{mode} = plan`, or `{preview_swarm_topology}` alongside `{mode} = default`, is a validation error rather than a silently inert value. Naming either without naming `{mode}` resolves the mode instead (see Resolving the mode).
- `{max_iterations}` MUST be an integer `>= 1`.
- `{model_mix} = per-partition` and the `partitioned` / `staged` topologies share the one `{num_partitions}`; there is no second partition count to reconcile.
- A mode the topology skips does not carry its prerequisite: `{test_command}` and `{aggregator}` are required only for the modes that actually run.

### Selection compatibility

| Topology | Modes that run | Modes reported as `skipped` |
|---|---|---|
| `parallel` | every resolved mode, over the surviving members | — |
| `partitioned` | every resolved mode, once within each partition and then once globally over the partition outcomes | — |
| `staged` | every resolved mode, over the surviving members of every wave | — |
| `pipeline` | `manual` and `auto-best`, ranking stage branches with the deepest passing stage winning ties — that tie-break replaces the mode's diff-size one, because a later stage's branch contains every earlier stage | `synthesize`, `vote`, `hybrid`, `tournament`, `consensus` — `skipped: pipeline stages are cumulative, not independent candidates` |

`{min_successes}` stays a swarm-wide floor under every topology. A `partitioned` group with no survivors reports `under-floor` in its own partition block while the other groups still report their outcomes.

### Upstream context

Members in a `staged` wave after the first, and in every `pipeline` stage after the first, receive the verbatim `{task}` plus a delimited `## Upstream Context` block carrying the previous wave's or stage's per-member summaries, branch names, and test results. That block is text the swarm writes into the member's task; members still never read a sibling worktree. `parallel` and `partitioned` members receive the verbatim `{task}` and nothing else.
