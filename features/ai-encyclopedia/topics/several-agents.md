# Several agents: subagents, parallel work and long runs

Written 2026-12-26 from the sources in [sources.md](../sources.md).

## Summary

- Add agents when the work splits cleanly, not to get a smarter answer (AG1, AG2).
- One agent usually beats two on connected features (AG3).
- For long runs, a separate check and a written handoff matter more than the number of agents (AG4, AG5).

## Current claims

### AG1. Match the number of agents to the shape of the task
- **Claim:** In 260 tested setups, several agents gained up to 80.8% on work that splits into parts. They lost about 39% to 70% on step-by-step planning.
- **Source:** S26 (December 2025, revised 2026-04-08)
- **Evidence:** measured study. The large gain was in financial analysis, not coding.
- **Recheck by:** 2027-06-26

### AG2. Good uses are parallel work, noisy output and independent review
- **Claim:** Subagents cost extra tokens and may be slower, because each has to gather context again. Handing over the same task does not improve the answer.
- **Sources:** S7 (undated), S8 (undated)
- **Evidence:** vendor guidance; the last sentence is from S7 only
- **Recheck by:** 2027-01-26

### AG3. Do not split connected features between agents
- **Claim:** Two cooperating agents reached about 25% success, roughly half of what one agent achieved doing both features. Messaging reduced merge conflicts but did not significantly raise success.
- **Source:** S27 (2026-01-26)
- **Evidence:** measured study, 652 task pairs
- **Applies to:** GPT-5 and Claude Sonnet 4.5 with equal agents and no leader. Newer models were not tested.
- **Recheck by:** 2027-01-26

### AG4. Separate the builder from the checker when a task is at the edge of ability
- **Claim:** A planner, builder and evaluator setup helped on hard long tasks. On tasks the model already handles, the evaluator was unnecessary overhead.
- **Source:** S1 (2026-03-24, modified 2026-10-18)
- **Evidence:** one vendor team's experience
- **Applies to:** Claude Opus 4.6
- **Recheck by:** 2027-01-26

### AG5. Give parallel agents separate working copies
- **Claim:** Git worktrees let several agents work at once without overwriting each other's files. PT4 covers what they do not separate.
- **Sources:** S5 (2026-01-09), S7 (undated)
- **Evidence:** vendor guidance, consistent across two vendors
- **Recheck by:** 2027-03-26

## Gaps

- No independent test of led teams, where one agent assigns and checks the work, was found for coding.
