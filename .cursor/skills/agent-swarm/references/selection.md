# Selection

Read this file to resolve `{selection_modes}` and to aggregate the surviving members.

## Selection Modes (run in parallel)

All modes listed in the resolved `{selection_modes}` run independently over the surviving members; each emits its own outcome block. Each mode is a read-only pass over the same data, so running several is cheap and gives the caller a side-by-side comparison. The one exception is `vote` under `{peer_review} = true`, whose ballot launches extra agents.

| Mode | Decision rule | Requires |
|---|---|---|
| `manual` | Present per-member report; user picks zero or one branch | nothing extra |
| `auto-best` | Rank by `{test_command}` exit (0 wins); break ties on smaller diff, fewer files touched, lower-index slot | `{test_command}` |
| `synthesize` | Run `{aggregator}` over surviving members; emit one merged artifact (no branch is merged) | `{aggregator}` |
| `vote` | Group members by output equivalence (test result + structural diff hash); pick largest group; tie-break on lower-index. Under `{peer_review} = true`, the peer ballot decides instead (see Peer Review) | `{test_command}` or comparable signature; neither under `{peer_review} = true` |
| `hybrid` | Filter to members passing `{test_command}`, then run `{aggregator}` over the filtered subset (or fall back to manual pick if synthesis is inappropriate for the artifact type) | `{test_command}` AND `{aggregator}` |
| `tournament` | Pairwise comparisons reduce `2^k` members to `1`; requires comparison cost to be cheap relative to member cost | `{test_command}`; `{num_agents}` MUST be a power of 2 |
| `consensus` | Strict per-hunk overlap across members; emit only the agreed subset as a unified diff plus a list of contested hunks | comparable diffs |

When `{selection_modes} = auto` (the default), the skill includes every mode whose prerequisites are met and whose rule the resolved `{topology}` supports (see Selection compatibility). Skipped modes appear in the Aggregation section as `skipped: <missing prerequisite>` or `skipped: <topology reason>` so the omission is auditable.

### Peer Review

Under `{peer_review} = true`, `vote` runs as a ballot:

1. **Candidates** are the surviving members the pass covers, minus any that failed `{test_command}` when it is set.
2. **Reviewers** are one fresh read-only agent per surviving member, on that slot's model, with at most `{parallel_agents}` running at once. Each gets the verbatim `{task}` plus every candidate's diff and test result except its own slot's, as text under neutral labels (`A`, `B`, …) that reveal neither slot nor model. Reviewers create no worktree and edit nothing.
3. **Ballots** name one label and give a one-line reason. A missing or invalid ballot, or a reviewer that outlives `{relaunch_on_hang_after}`, is an abstention; reviewers are never replaced.
4. **The winner** has the most ballots; ties break on smaller diff, then lower-index slot. With no valid ballot the outcome is `no-consensus`.

With fewer than 3 survivors, `vote` reports `skipped: peer review needs 3 survivors`. Under `partitioned`, the partition pass limits the candidates but not the reviewers: round 1 has every reviewer cast one ballot per partition, and round 2 is the global ballot over the partition winners.

### Collapse Check

After the floor check, compare the surviving members' `git diff -w {base_branch}..<branch>` outputs pairwise. The swarm has collapsed when at least two members survive and every pair changes the same files and shares at least 90% of its changed lines: added and removed lines in common, divided by the larger diff's count. Two empty diffs share 100%. `pipeline` skips the check, because its stages are cumulative.

Collapse is a report, not a verdict: it changes no selection outcome. Extra members added no signal, so suggest a single agent for the next iteration. When agreement was the goal (`{pattern}` is `sanity` or `consensus`, or `T4` fired), report it as confirmation instead.
