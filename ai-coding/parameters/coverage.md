# Coverage

Per-artifact index, intended to cover every declared parameter: each is mapped
to its canonical card (or its artifact-specific entry) and concern file.
Spellings are exactly as they appear in each artifact.

The artifact sources live under `ai-coding/plugins/<plugin>/{commands,skills}/`
and are flattened into the repo-root `.cursor/{commands,skills}/` and
`.claude/{commands,skills}/` symlink directories; this wiki tracks the plugin
sources.

## Commands

### [critique](../commands/critique.md)

| Parameter | Canonical card | Concern |
|---|---|---|
| `{context}` | [`context`](concerns/intent.md#context) | intent |
| `{criteria}` | artifact-specific | [constraints](concerns/constraints.md#artifact-specific) |
| `{model}` | artifact-specific | [models](concerns/models.md#artifact-specific) |
| `{parallel}` | [`concurrency`](concerns/replication.md#concurrency) | replication |
| `{num_experiments}` | [`candidate_count`](concerns/replication.md#candidate_count) | replication |
| `-i` / `--interactive` | [`interactive`](concerns/interaction.md#interactive) | interaction |

### [meta-prompt](../commands/meta-prompt.md)

| Parameter | Canonical card | Concern |
|---|---|---|
| `{input}` | artifact-specific | [intent](concerns/intent.md#artifact-specific) |
| `{update_mode}` | [`write_gate` family](concerns/lifecycle.md#write_gate-family) | lifecycle |
| `{style}` / `{styles}` | artifact-specific | [composition](concerns/composition.md#artifact-specific) |
| `{save_path}` | [`artifact_path`](concerns/io.md#artifact_path) | io |
| `{worktree}` | [`worktree_name`](concerns/isolation.md#worktree_name) | isolation |
| `{n}` | [`candidate_count`](concerns/replication.md#candidate_count) | replication |
| `{k}` | [`concurrency`](concerns/replication.md#concurrency) | replication |
| `{focus_hints}` | artifact-specific | [composition](concerns/composition.md#artifact-specific) |
| `{auto_save_winner}` | artifact-specific | [lifecycle](concerns/lifecycle.md#artifact-specific) |
| `--interactive` / `-i` | [`interactive`](concerns/interaction.md#interactive) | interaction |

### [designer](../plugins/design-suite/commands/designer.md)

A preset over the [designer](#designer-1) skill: it pins `mode=propose` and forwards
everything else. Knobs not listed here are the skill's.

| Parameter | Canonical card | Concern |
|---|---|---|
| `{traits}` | [`traits`](concerns/composition.md#traits) | composition |
| `{target}` | [`context`](concerns/intent.md#context) | intent |

### [merge-commit-push](../plugins/git-operations/commands/merge-commit-push.md)

| Parameter | Canonical card | Concern |
|---|---|---|
| `{source_branch}` | artifact-specific | [lifecycle](concerns/lifecycle.md#artifact-specific) |
| `{target_branch}` | artifact-specific | [lifecycle](concerns/lifecycle.md#artifact-specific) |
| `{merge_strategy}` | artifact-specific | [lifecycle](concerns/lifecycle.md#artifact-specific) |
| `{remote}` | [`remote`](concerns/lifecycle.md#remote) | lifecycle |
| `{commit_message}` | artifact-specific | [lifecycle](concerns/lifecycle.md#artifact-specific) |
| `{include_push}` | artifact-specific | [lifecycle](concerns/lifecycle.md#artifact-specific) |

### [wrap-up](../commands/wrap-up.md)

| Parameter | Canonical card | Concern |
|---|---|---|
| `{base_branch}` | [`base_branch`](concerns/isolation.md#base_branch) | isolation |
| `{remote}` | [`remote`](concerns/lifecycle.md#remote) | lifecycle |
| `{archive_root}` | artifact-specific | [io](concerns/io.md#artifact-specific) |
| `{rollup}` | artifact-specific | [selection](concerns/selection.md#wrap-up) |
| `{rollup_threshold}` | artifact-specific | [selection](concerns/selection.md#wrap-up) |
| `{include_categories}` | artifact-specific | [isolation](concerns/isolation.md#artifact-specific) |
| `{exclude_categories}` | artifact-specific | [isolation](concerns/isolation.md#artifact-specific) |
| `{delete_after_merge}` | [`delete_worktree`](concerns/isolation.md#delete_worktree) | isolation |
| `{event_log_path}` | artifact-specific | [io](concerns/io.md#artifact-specific) |
| `{trajectory_path}` | artifact-specific | [io](concerns/io.md#artifact-specific) |
| `{learnings_path}` | artifact-specific | [io](concerns/io.md#artifact-specific) |
| `{save_trajectory}` | artifact-specific | [lifecycle](concerns/lifecycle.md#artifact-specific) |
| `-i` / `--interactive` | [`interactive`](concerns/interaction.md#interactive) | interaction |

### [address-worklist-commit-loop](../plugins/ticket-operations/commands/address-worklist-commit-loop.md)

| Parameter | Canonical card | Concern |
|---|---|---|
| `{worklist}` | artifact-specific | [intent](concerns/intent.md#artifact-specific) |
| `{mode}` | [`approval_mode`](concerns/interaction.md#approval_mode) | interaction |
| `{max_items}` | artifact-specific | [constraints](concerns/constraints.md#artifact-specific) |
| `{commit_scope}` | artifact-specific | [lifecycle](concerns/lifecycle.md#artifact-specific) |
| `{verify_command}` | [`test_command`](concerns/constraints.md#test_command) | constraints |
| `{on_failure}` | artifact-specific | [robustness](concerns/robustness.md) |
| `{dry_run}` | [`write_gate` family](concerns/lifecycle.md#write_gate-family) | lifecycle |

### [save-session-state](../commands/save-session-state.md)

| Parameter | Canonical card | Concern |
|---|---|---|
| `{output_path}` | [`artifact_path`](concerns/io.md#artifact_path) | io |
| `{format}` | artifact-specific | [io](concerns/io.md#artifact-specific) |
| `{mode}` | [`write_gate` family](concerns/lifecycle.md#write_gate-family) | lifecycle |
| `{workspace_roots}` | artifact-specific | [io](concerns/io.md#artifact-specific) |
| `{transcript_paths}` | artifact-specific | [io](concerns/io.md#artifact-specific) |
| `{include_sections}` | artifact-specific | [io](concerns/io.md#artifact-specific) |
| `-i` / `--interactive` | [`interactive`](concerns/interaction.md#interactive) | interaction |

### [soft-shutdown](../commands/soft-shutdown.md)

| Parameter | Canonical card | Concern |
|---|---|---|
| `{session_branches}` | artifact-specific | [isolation](concerns/isolation.md#artifact-specific) |
| `{session_worktrees}` | artifact-specific | [isolation](concerns/isolation.md#artifact-specific) |
| `{base_branch}` | [`base_branch`](concerns/isolation.md#base_branch) | isolation |
| `{remote}` | [`remote`](concerns/lifecycle.md#remote) | lifecycle |
| `{todo_source}` | artifact-specific | [interaction](concerns/interaction.md#artifact-specific) |
| `{allow_unpushed}` | artifact-specific | [lifecycle](concerns/lifecycle.md#artifact-specific) |
| `-i` / `--interactive` | [`interactive`](concerns/interaction.md#interactive) | interaction |

### [ralph-design](../plugins/design-suite/commands/ralph-design.md)

A preset over the [designer](#designer-1) skill: it pins `mode=walkthrough` and
presets `traits=[declarative]`, `approval=interactive`,
`stop_condition=user-signals-done`, and `persistence=codebase`. Every preset except
`mode` is overridable inline, and every other knob is the skill's. The retired
`{design_skill}` path parameter is replaced by the skill's `traits` knob.

| Parameter | Canonical card | Concern |
|---|---|---|
| `{domain}` | [`context`](concerns/intent.md#context) | intent |

## Skills

### [worktree-task](../skills/worktree-task/SKILL.md)

| Parameter | Canonical card | Concern |
|---|---|---|
| `{task}` | [`task`](concerns/intent.md#task) | intent |
| `{base_branch}` | [`base_branch`](concerns/isolation.md#base_branch) | isolation |
| `{worktree_name}` | [`worktree_name`](concerns/isolation.md#worktree_name) | isolation |
| `{delete_worktree}` | [`delete_worktree`](concerns/isolation.md#delete_worktree) | isolation |
| `{merge_mode}` | [`merge_mode`](concerns/lifecycle.md#merge_mode) | lifecycle |
| `{test_command}` | [`test_command`](concerns/constraints.md#test_command) | constraints |
| `{agent_model}` | [`agent_model`](concerns/models.md#agent_model) | models |
| `{parallelism}` | [`candidate_count`](concerns/replication.md#candidate_count) | replication |
| `{concurrency}` | [`concurrency`](concerns/replication.md#concurrency) | replication |
| `{num_partitions}` | [`partition_count`](concerns/replication.md#partition_count) | replication |
| `{stop_condition}` | [`stop_condition`](concerns/constraints.md#stop_condition) | constraints |

### [agent-swarm](../skills/agent-swarm/SKILL.md)

| Parameter | Canonical card | Concern |
|---|---|---|
| `{num_agents}` (aliases `{n}`, `{num}`) | [`candidate_count`](concerns/replication.md#candidate_count) | replication |
| `{topology}` | artifact-specific | [replication](concerns/replication.md#artifact-specific) |
| `{mode}` | [`approval_mode`](concerns/interaction.md#approval_mode) | interaction |
| `{preview_swarm_topology}` | artifact-specific | [reporting](concerns/reporting.md#agent-swarm) |
| `{max_iterations}` | [`max_iterations`](concerns/constraints.md#max_iterations) | constraints |
| `{parallel_agents}` (aliases `{p}`, `{parallel}`) | [`concurrency`](concerns/replication.md#concurrency) | replication |
| `{model_mix}` | artifact-specific | [models](concerns/models.md#artifact-specific) |
| `{num_partitions}` | [`partition_count`](concerns/replication.md#partition_count) | replication |
| `{selection_modes}` | artifact-specific | [selection](concerns/selection.md#agent-swarm) |
| `{peer_review}` | artifact-specific | [selection](concerns/selection.md#agent-swarm) |
| `{test_command}` | [`test_command`](concerns/constraints.md#test_command) | constraints |
| `{aggregator}` | artifact-specific | [selection](concerns/selection.md#agent-swarm) |
| `{min_successes}` | artifact-specific | [selection](concerns/selection.md#agent-swarm) |
| `{relaunch_on_hang_after}` | artifact-specific | [robustness](concerns/robustness.md#agent-swarm) |
| `{replacement_policy}` | artifact-specific | [robustness](concerns/robustness.md#agent-swarm) |
| `{cost_cap}` | artifact-specific | [robustness](concerns/robustness.md#agent-swarm) |
| `{pattern}` | artifact-specific | [composition](concerns/composition.md#artifact-specific) |

### [design-skill](../plugins/design-suite/skills/design-skill/SKILL.md)

Knobs are unbraced `key=value` tokens.

| Parameter | Canonical card | Concern |
|---|---|---|
| `trait_name` | artifact-specific | [intent](concerns/intent.md#artifact-specific) |
| `description` | artifact-specific | [intent](concerns/intent.md#artifact-specific) |
| `mode` | [`authoring_mode`](concerns/interaction.md#authoring_mode) | interaction |
| `force` | artifact-specific | [lifecycle](concerns/lifecycle.md#artifact-specific) |
| `persistence` | [`write_gate` family](concerns/lifecycle.md#write_gate-family) | lifecycle |
| `artifact_path` | [`artifact_path`](concerns/io.md#artifact_path) | io |
| `use_worktree` | [`use_worktree`](concerns/isolation.md#use_worktree) | isolation |
| `max_iterations` | [`max_iterations`](concerns/constraints.md#max_iterations) | constraints |

### [designer](../plugins/design-suite/skills/designer/SKILL.md)

Knobs are unbraced `key=value` tokens. The `/designer` and `/ralph-design` commands
are presets over this skill and add no knobs of their own.

| Parameter | Canonical card | Concern |
|---|---|---|
| `traits` | [`traits`](concerns/composition.md#traits) | composition |
| `target` | [`context`](concerns/intent.md#context) | intent |
| `mode` | [`authoring_mode`](concerns/interaction.md#authoring_mode) | interaction |
| `approval` | [`approval_mode`](concerns/interaction.md#approval_mode) | interaction |
| `stop_condition` | [`stop_condition`](concerns/constraints.md#stop_condition) | constraints |
| `precedence` | artifact-specific | [composition](concerns/composition.md#artifact-specific) |
| `fan_out` | [`candidate_count`](concerns/replication.md#candidate_count) | replication |
| `deliverable_shape` | artifact-specific | [composition](concerns/composition.md#artifact-specific) |
| `audience` | artifact-specific | [composition](concerns/composition.md#artifact-specific) |
| `depth` | artifact-specific | [composition](concerns/composition.md#artifact-specific) |
| `persistence` | [`write_gate` family](concerns/lifecycle.md#write_gate-family) | lifecycle |
| `artifact_path` | [`artifact_path`](concerns/io.md#artifact_path) | io |
| `use_worktree` | [`use_worktree`](concerns/isolation.md#use_worktree) | isolation |
| `base_branch` | [`base_branch`](concerns/isolation.md#base_branch) | isolation |
| `worktree_name` | [`worktree_name`](concerns/isolation.md#worktree_name) | isolation |
| `max_iterations` | [`max_iterations`](concerns/constraints.md#max_iterations) | constraints |
| `agent_model` | [`agent_model`](concerns/models.md#agent_model) | models |

### [prompt-template-library](../skills/prompt-template-library/SKILL.md)

| Parameter | Canonical card | Concern |
|---|---|---|
| `--interactive-template` | [`interactive`](concerns/interaction.md#interactive) | interaction |

### [trajectory-snapshot](../skills/trajectory-snapshot/SKILL.md)

| Parameter | Canonical card | Concern |
|---|---|---|
| `{filename_format}` | artifact-specific | [io](concerns/io.md#artifact-specific) |
| `{granularity}` | artifact-specific | [reporting](concerns/reporting.md#trajectory-snapshot) |
| `{coding_tool}` | artifact-specific | [io](concerns/io.md#artifact-specific) |

### [ticket-crud](../plugins/ticket-operations/skills/ticket-crud/SKILL.md)

| Parameter | Canonical card | Concern |
|---|---|---|
| `{operation}` | artifact-specific | [lifecycle](concerns/lifecycle.md#artifact-specific) |
| `{dry_run}` | [`write_gate` family](concerns/lifecycle.md#write_gate-family) | lifecycle |
| `{source}` / `{analysis}` | artifact-specific | [intent](concerns/intent.md#artifact-specific) |
| `{ticket_template}` | artifact-specific | [composition](concerns/composition.md#artifact-specific) |
| `{granularity}` | artifact-specific | [io](concerns/io.md#artifact-specific) |
| `{min_severity}` | artifact-specific | [constraints](concerns/constraints.md#artifact-specific) |
| `{id_prefix}` | artifact-specific | [io](concerns/io.md#artifact-specific) |
| `{output_dir}` | artifact-specific | [io](concerns/io.md#artifact-specific) |
| `{on_existing}` | artifact-specific | [lifecycle](concerns/lifecycle.md#artifact-specific) |
| `{persistence}` | [`write_gate` family](concerns/lifecycle.md#write_gate-family) | lifecycle |
| `{emit_worklist}` | artifact-specific | [lifecycle](concerns/lifecycle.md#artifact-specific) |
| `-i` / `--interactive` | [`interactive`](concerns/interaction.md#interactive) | interaction |
| `{target}` | [`context`](concerns/intent.md#context) | intent |
| `{patch}` | artifact-specific | [io](concerns/io.md#artifact-specific) |
| `{projection}` | artifact-specific | [lifecycle](concerns/lifecycle.md#artifact-specific) |
| `{legacy}` | artifact-specific | [lifecycle](concerns/lifecycle.md#artifact-specific) |
| `{legacy_worklist}` | artifact-specific | [io](concerns/io.md#artifact-specific) |
| `{legacy_accept}` | artifact-specific | [constraints](concerns/constraints.md#artifact-specific) |
| `{mode}` | [`approval_mode`](concerns/interaction.md#approval_mode) | interaction |
| `{approve}` | artifact-specific | [interaction](concerns/interaction.md#artifact-specific) |
| `{operation_id}` | artifact-specific | [lifecycle](concerns/lifecycle.md#artifact-specific) |
| `{commit}` | artifact-specific | [lifecycle](concerns/lifecycle.md#artifact-specific) |
| `{recovery}` | artifact-specific | [robustness](concerns/robustness.md) |

### [ticket-execute](../plugins/ticket-operations/skills/ticket-execute/SKILL.md)

| Parameter | Canonical card | Concern |
|---|---|---|
| `{target}` | [`context`](concerns/intent.md#context) | intent |
| `{select}` | artifact-specific | [selection](concerns/selection.md) |
| `{mode}` | [`approval_mode`](concerns/interaction.md#approval_mode) | interaction |
| `{verify_command}` | [`test_command`](concerns/constraints.md#test_command) | constraints |
| `{commit_scope}` | artifact-specific | [lifecycle](concerns/lifecycle.md#artifact-specific) |
| `{on_failure}` | artifact-specific | [robustness](concerns/robustness.md) |
| `{recovery}` | artifact-specific | [robustness](concerns/robustness.md) |
| `{legacy_worklist}` | artifact-specific | [lifecycle](concerns/lifecycle.md#artifact-specific) |
| `{dry_run}` | [`write_gate` family](concerns/lifecycle.md#write_gate-family) | lifecycle |

### No parameter surface

Two skills declare no parameters, knobs, or flags — they activate
contextually (or are invoked manually) and are procedural rather than
knob-driven:

- [conventional-commits](../plugins/git-operations/skills/conventional-commits/SKILL.md)
- [minimal-diffs](../plugins/git-operations/skills/minimal-diffs/SKILL.md)

The `declarative` and `deterministic` design traits are no longer skills. They are
trait cards under
[designer/traits/](../plugins/design-suite/skills/designer/traits/), loaded through
the `designer` skill's trait map and selected with its `traits` knob.
