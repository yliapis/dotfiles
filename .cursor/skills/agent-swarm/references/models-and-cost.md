# Models, replacements, and cost

Read this file to assign models, to replace hung members, and to project cost.

## Model-Mix Strategies

Three shapes, dispatched through `worktree-task`'s `{agent_model}` parameter:

- **`broadcast`** — one model identifier broadcast to every member. Variance from sampling alone. Default.
- **`per-agent`** — list of length `{num_agents}`, one model per slot positionally. Use for explicit head-to-head model comparison.
- **`per-partition`** — list of length `{num_partitions}`, broadcast across `{num_agents} / {num_partitions}` contiguous slots. Use for "k samples per model" comparisons.

Validation: list-by-agent length MUST equal `{num_agents}`; list-by-partition length MUST equal `{num_partitions}`, and `{num_partitions}` MUST divide `{num_agents}` evenly. Those lengths describe the caller's input. The swarm resolves it once into a per-slot assignment over the global slots `1..{num_agents}` — expanding a `per-partition` list across its slices — and then hands each `worktree-task` invocation the slots it owns: all `{num_agents}` of them under `parallel` and `partitioned`, the wave's slice under `staged`, the stage's single identifier under `pipeline`. Each invocation therefore receives a scalar when its slots share one model, or a list whose length equals that invocation's `{parallelism}`, which is exactly the child's check (see Workflow step 8). Expanding before dispatch keeps the child from having to choose between its two accepted list shapes.

## Replacement Policy

`{replacement_policy}` controls hang recovery. Replacements multiply spend, so opt-in is required.

- **`off`** (default) — killed members end as `incomplete`; no replacement is launched.
- **`replace-up-to-n`** — each slot may respawn at most once. Total replacement budget is `{num_agents}`. A replacement that itself hangs ends as `incomplete`.
- **`replace-up-to-budget`** — replacements continue while `{cost_cap}` projection still allows; pending replacements are cancelled when the cap is crossed. Requires `{cost_cap}` to be set.

A replacement counts toward `{min_successes}` only if the replacement itself reports `success`.

## Cost Cap and Projection

When `{cost_cap}` is set, the workflow runs a cost projection before dispatch:

```
projected = ({num_agents} + projected_replacements + projected_reviews) × per_agent_estimate
```

`projected_reviews` is `0` unless `{peer_review} = true`, when it is `{num_agents}` per ballot round: one round, or two under `partitioned`.

If `projected > {cost_cap}`, propose the largest `{num_agents}` value that fits the cap and wait for user approval. NEVER silently shrink. Without `{cost_cap}`, no pre-launch gate runs and cost is reported only via emitted events and the post-run report.

Token spend follows `{num_agents}` under every topology. A wall-clock `{cost_cap}` MUST instead be projected against serial depth: `{num_agents}` stages under `pipeline`, `{num_partitions}` waves under `staged`, and `ceil({num_agents} / {parallel_agents})` batches under `parallel` and `partitioned`. Each peer-review ballot round adds `ceil({num_agents} / {parallel_agents})` more batches.
