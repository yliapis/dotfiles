# Interaction modes

Read this file to resolve `{mode}` and to run the `plan` loop.

## Interaction Modes

The gate decides whether to swarm; `{mode}` decides how much of the design the user sees and settles before it dispatches. Every mode states the plan in text — the Swarm Plan section is never optional. Three things in this skill are spelled "mode" and none of them overlap: `{mode}` here, `{selection_modes}` for reducing candidates to an outcome, and the `{merge_mode}` handed to `worktree-task`.

| Mode | Draws the topology | Pauses | Use for |
|---|---|---|---|
| `default` | no | no | A settled request. The text plan is the whole story and the swarm runs. |
| `preview` | yes | no | A run the caller wants on the record. The diagram lands in the report and the swarm runs anyway. |
| `interactive` | yes | one go/no-go before the first worktree | A user in the loop who wants to see the shape before paying for it. |
| `plan` | yes, once per round | every round, until the design is verified, declined, or out of rounds | Designing the swarm itself, when the shape is the open question. |

### Resolving the mode

An invocation that names `{mode}` wins outright; an unknown value is rejected there and then, before anything else resolves. Otherwise walk these cues in order and take the first that matches:

| Cue | Resolved `{mode}` |
|---|---|
| The user asks to design, plan, or think through the swarm's shape, asks what shape it should be, or says not to run it yet | `plan` |
| The user asks to approve, confirm, or check the swarm before it runs | `interactive` |
| The user asks to see, show, or record the shape, without asking to approve it | `preview` |
| The invocation names `{max_iterations}` | `plan` |
| The invocation names `{preview_swarm_topology}` | `preview` |
| Nothing above matches — the request is settled, another agent dispatches it, or no user is in the loop | `default` |

What the user asked for outranks what they parameterized, which is why the two knob rows sit below the three intent rows: `{preview_swarm_topology}` names a format for a drawing the user may have asked to iterate on. A named knob still narrows the field, though — skip any intent row whose mode would ignore a knob the invocation named, so "show me the shape first" with `{max_iterations}` set lands on `plan` rather than colliding with the pairing rule. Only an invocation that names `{mode}` itself can strand a knob, and that collision is a validation error.

A knob row changes how much of the design the user sees, never whether the swarm would have run: a settled request that also names a format draws its shape and dispatches, exactly as `default` would have. A user merely being present is not a cue either — an ordinary "run a swarm on X" from a person is a settled request and resolves to `default`.

Record the resolved value and its source: `invocation` when `{mode}` was named, `parameter` when a knob row decided it, `context` when an intent row did, naming the row in the latter two cases. An ambiguous context is not a reason to ask; it resolves to `default`.

### The `plan` loop

`plan` is the one mode that owns resolution rather than inheriting it, because the parameters are what the user came to settle. A round is:

1. Re-run steps 3 through 6 of the Workflow so the pattern, the selection modes, the validation, and the cost projection all follow the current design. Any default derived from a value the revision changed is re-derived rather than carried over: `{parallel_agents}` does not stay at `6` because `{num_agents}` used to be `6`. A proposal the user has not overridden does carry forward as the current value, still labeled a proposal.
2. Render the topology per Topology Preview.
3. Report the design in the Output Format's pre-dispatch sections, ending with `### Plan Revision`: what changed since the previous round, and the open decisions worth the user's attention.
4. Take the user's answer, and check verification before the cap. A revision opens the next round. Verification ends the loop and dispatches the design exactly as last rendered. A decline ends the run.

Two rules keep the loop usable for a design that is not finished yet:

- **Unnamed shape parameters become proposals.** Under `plan`, every shape parameter the invocation did not name — `{num_agents}`, `{topology}`, `{num_partitions}`, `{model_mix}`, `{parallel_agents}` — is a proposal, whether the round took it from a documented default or drew it from the Sizing Heuristics, the Topology Catalog, and the Pattern Catalog. A default is the skill's suggestion, and `plan` exists to put those suggestions in front of the user rather than behind them; `{num_agents}`, which has no default at all, is proposed rather than failing validation for being absent. Nothing executable is ever proposed: `{test_command}` and `{aggregator}` stay unset until the user supplies them, and the selection modes that need them stay skipped. Everything outside that list keeps its ordinary default. Proposals are labeled as such in `### Plan Revision` and bind nothing until the user verifies the design.
- **A revision that fails validation costs a round, not the run.** Report the rule that failed in `### Plan Revision`, keep the last valid design on the table, restate its diagram without emitting a new preview event, and ask again. Only a failure in the invocation as it arrived — before round 1 renders anything — aborts outright.
- **A cost-cap question rides in the same round.** When the projection blocks the current design, its question goes in `### Plan Revision` ahead of the design question, and the round ends only once both are answered.

The loop ends in one of three terminal states, and only the first dispatches: `verified`, `declined`, or `plan-cap-hit`, which fires when a round ends unverified and the completed round count equals `{max_iterations}`. Rounds are numbered from `1`, a round that changes no parameter still counts, and `{max_iterations} = 1` therefore means one answerable round: the final round's `### Plan Revision` says so, because at the cap a revision and a decline reach the same place. No worktree exists until the loop ends in `verified`, so revisions cost only the rendering.
