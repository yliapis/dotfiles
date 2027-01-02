# Topology preview

Read this file when the resolved `{mode}` draws the topology, which is every mode except `default`.

## Topology Preview

Every mode except `default` draws the resolved plan as a diagram, so the caller sees the shape before paying for it. The diagram reads resolved values only — slot count, per-slot model, group / wave / stage boundaries, base branches, and the resolved selection modes — so it renders after validation and after the cost projection settles, and before the first worktree. Under `plan` it renders once per round, always showing the design the current round is asking about.

- `{preview_swarm_topology}` picks the format. `mermaid` (default) emits one fenced ` ```mermaid ` block; `ascii` emits one fenced plain block; `both` emits the mermaid block followed by the ascii block. Both formats carry the same labels and obey the same rules below.
- The root node states the topology, `{num_agents}`, the concurrency actually in effect (the Topology Catalog's effective-concurrency column, so `min({parallel_agents}, wave size)` under `staged`), the grouping count when the topology has one, and `{base_branch}` when every member forks from it. Only `pipeline` puts a base branch on each node, because only there do they differ.
- Every slot node carries its own resolved model, which keeps a `per-agent` mix readable and gives the fold rule a uniform label to work on; group nodes carry only their own label. Under `plan`, every proposed value ends in `?` wherever it appears, field by field on the root node included, so the diagram says which numbers the user has yet to choose.
- When the unfolded diagram would draw more than 12 slot nodes, fold each run of identically-configured adjacent slots into one node (one line, in `ascii`) labeled with its slot range and count (`slots 3-12 · sonnet ×10`). A run never crosses a group, wave, or stage boundary. Runs of one never fold, so a `per-agent` mix or a swarm of single-member waves draws every slot: the threshold trims repetition rather than capping diagram size.
- When the `{cost_cap}` projection blocks the run, its approval settles first (Workflow step 6), so the diagram always shows the post-resize plan — the one that will actually dispatch — or is skipped entirely when the user declines the resize and nothing dispatches. The resize question and the mode's own question stay separate answers, because a resize approval is not approval of the shape. Under `plan`, the projection re-runs every round and asks again whenever the current design exceeds the cap at a size the user has not already approved.
- Skipped selection modes stay out of the diagram; the Aggregation section reports them.

Templates, one per topology, with resolved values substituted into the labels:

`parallel`, `{num_agents} = 4`:

```mermaid
flowchart TD
  S["swarm · parallel · n=4 · concurrency=4<br/>base main"]
  S --> A1["slot 1 · sonnet"]
  S --> A2["slot 2 · sonnet"]
  S --> A3["slot 3 · sonnet"]
  S --> A4["slot 4 · sonnet"]
  A1 --> SEL{{"selection · auto-best, vote"}}
  A2 --> SEL
  A3 --> SEL
  A4 --> SEL
```

`partitioned`, `{num_agents} = 6`, `{num_partitions} = 3`:

```mermaid
flowchart TD
  S["swarm · partitioned · n=6 · concurrency=6 · partitions=3<br/>base main"]
  subgraph P1["partition 1"]
    A1["slot 1 · opus"]
    A2["slot 2 · opus"]
  end
  subgraph P2["partition 2"]
    A3["slot 3 · sonnet"]
    A4["slot 4 · sonnet"]
  end
  subgraph P3["partition 3"]
    A5["slot 5 · haiku"]
    A6["slot 6 · haiku"]
  end
  S --> P1
  S --> P2
  S --> P3
  P1 --> SEL{{"partition pass, then global · auto-best"}}
  P2 --> SEL
  P3 --> SEL
```

`staged`, `{num_agents} = 6`, `{num_partitions} = 3` waves:

```mermaid
flowchart TD
  S["swarm · staged · n=6 · concurrency=2 · waves=3<br/>base main"]
  subgraph W1["wave 1"]
    A1["slot 1 · sonnet"]
    A2["slot 2 · sonnet"]
  end
  subgraph W2["wave 2"]
    A3["slot 3 · sonnet"]
    A4["slot 4 · sonnet"]
  end
  subgraph W3["wave 3"]
    A5["slot 5 · opus"]
    A6["slot 6 · opus"]
  end
  S --> W1
  W1 -. "upstream context" .-> W2
  W2 -. "upstream context" .-> W3
  W1 --> SEL{{"selection · synthesize"}}
  W2 --> SEL
  W3 --> SEL
```

`pipeline`, `{num_agents} = 3`:

```mermaid
flowchart TD
  S["swarm · pipeline · n=3 · concurrency=1"] --> T1["stage 1 · sonnet<br/>base main"]
  T1 -->|"branch + summary"| T2["stage 2 · opus<br/>base stage-1 branch"]
  T2 -->|"branch + summary"| T3["stage 3 · opus<br/>base stage-2 branch"]
  T3 --> SEL{{"selection · auto-best, manual"}}
```

The `ascii` format carries the same labels as an indented tree: the root line as above, joining with ` · ` the fields the mermaid root splits with `<br/>`; one line per group, wave, or stage, with one line per slot beneath it; and a trailing line naming the resolved selection modes. Under `parallel`, which has no grouping, the slot lines hang directly off the root. Where the topology carries something between groups — the upstream context a `staged` wave hands the next, the branch a `pipeline` stage hands its successor — one line names it at the boundary, as `↓ upstream context` does below.

```
swarm · staged · n=6 · concurrency=2 · waves=3 · base main
├── wave 1
│   ├── slot 1 · sonnet
│   └── slot 2 · sonnet
│   ↓ upstream context
├── wave 2
│   ├── slot 3 · sonnet
│   └── slot 4 · sonnet
│   ↓ upstream context
└── wave 3
    ├── slot 5 · opus
    └── slot 6 · opus
selection · synthesize
```
