# Agent loops: keeping an agent working until it is done

Written 2026-12-26 from the sources in [sources.md](../sources.md).

## Summary

- In a loop, the agent acts, checks the result and repeats until a condition is met (LP1).
- The stop condition decides whether a loop works. Make it measurable and add a limit (LP2).
- For design as well as tests in the stop condition, see [design checks in the loop](design-checks.md).
- For scripts and building blocks, see [loop patterns](loop-patterns.md).
- Start with the simplest kind of loop, and avoid loops for work that needs taste or judgement (LP3, LP4).

## The main kinds

| Kind | Next round starts when | Stops when | Example |
| --- | --- | --- | --- |
| Turn by turn | You write a prompt | The agent judges it is done | Ordinary use |
| Goal | The previous turn ends | A second model confirms the condition, or a limit is reached | Claude Code /goal; no documented match in Droid (CD4) |
| Enforced check | The agent tries to stop | Your script passes | Stop hook in Claude Code or Droid |
| Timed | An interval passes | You cancel it, or the work is finished | /loop in Claude Code or Droid |
| Autoresearch loop | The last experiment is measured | You stop it, so add your own limit | Improve one number, and keep or revert each change ([Karpathy](karpathy.md)) |
| Ralph loop | The previous run ends | The spec or plan is complete | Same prompt each time, with an empty context |

Sources: S48 (undated), S49 (2026-06-30), S50 (2026-04-15), S106 (undated), S108 (undated), S135 (March 2026)

## Current claims

### LP1. A loop replaces step-by-step prompting, not clear instructions
- **Claim:** The loop removes the need to prompt each step. You still have to define the goal, the check and the limits.
- **Sources:** S51 (2026-08-14), S52 (2026-06-28)
- **Evidence:** practitioner and academic opinion
- **Recheck by:** 2027-03-26

### LP2. Write a measurable stop condition with a limit
- **Claim:** Name one end state, how to prove it, what must not change, and a cap such as "stop after 20 turns". Claude Code's goal checker reads only the conversation, so the proof must appear there.
- **Sources:** S48 (undated), S49 (2026-06-30), S51 (2026-08-14)
- **Evidence:** vendor documentation and practitioner experience
- **Applies to:** the checker detail is specific to Claude Code
- **Recheck by:** 2027-01-26

### LP3. Use loops for checkable work, not for judgement
- **Claim:** Migrations, failing tests and issue queues suit loops. Design quality and open exploration do not. Watch closely anything touching login, security or money.
- **Sources:** S51 (2026-08-14), S48 (undated)
- **Evidence:** practitioner and vendor guidance. ST2 has measured support for the split between checkable and judgement work.
- **Recheck by:** 2027-03-26

### LP4. The Ralph loop trades tokens for a clean context
- **Claim:** Each round starts with an empty context and the same prompt, working from a written plan. This avoids decline in long conversations but costs many tokens.
- **Source:** S50 (2026-04-15)
- **Evidence:** expert assessment. Thoughtworks rated it "Assess", meaning worth exploring, and it is not in the current edition.
- **Recheck by:** 2027-01-26

### LP5. Try a loop on a small slice first
- **Claim:** Pilot before a large run, use scripts for fixed steps, and do not poll more often than the thing being watched changes. The same command repeating with no change means the loop is stuck.
- **Sources:** S49 (2026-06-30), S51 (2026-08-14)
- **Evidence:** vendor and practitioner guidance
- **Recheck by:** 2027-03-26

## Gaps

- No controlled comparison of loops against ordinary prompting was found.
