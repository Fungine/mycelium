# Workflows: explore, plan, implement, review

Written 2026-12-26 from the sources in [sources.md](../sources.md).

## Summary

- Give a specific request, and settle open questions in a short written spec for larger work (WF1, WF2).
- Let the agent read before it edits (WF3).
- Keep changes small and review them yourself before asking anyone else to (WF4).
- Writing tests first is disputed. Having tests to run is not (WF5).

## Current claims

### WF1. Say what the agent cannot see
- **Claim:** Name the file, the symptom and what "fixed" looks like. OpenAI's version is goal, context, constraints and a "done when" condition.
- **Sources:** S7 (undated), S8 (undated)
- **Evidence:** vendor guidance, consistent across two vendors
- **Recheck by:** 2027-03-26

### WF2. Plan larger work in writing, and skip the plan for small fixes
- **Claim:** For unclear work, have the agent interview you, write a spec, then build from it in a fresh conversation. In practice people often skip specs for small tasks and bugs.
- **Sources:** S7 (undated), S8 (undated), S5 (2026-01-09), S40 (about August 2026)
- **Evidence:** vendor guidance for the method; interviews and repository data for how it is used
- **Recheck by:** 2027-03-26

### WF3. Gather context before editing, and validate after
- **Claim:** Agents that gathered context before editing and put effort into validation succeeded more often.
- **Source:** S37 (2026-04-02)
- **Evidence:** measured study; an association, not proof of cause
- **Recheck by:** 2027-06-26

### WF4. Keep pull requests small, and review them before sharing
- **Claim:** Do not open a pull request with code you have not reviewed and confirmed. Several small ones beat one big one, and each should carry evidence of your own checking.
- **Source:** S42 (updated 2026-03-04)
- **Evidence:** practitioner opinion. DORA also lists small batches among the practices that help (S32, 2026-03-17).
- **Recheck by:** 2027-03-26

### WF6. Specs go stale like any other document
- **Claim:** In public repositories, 81.5% of spec files had only one recorded commit. Users also reported agents drifting from the spec.
- **Source:** S40 (about August 2026)
- **Evidence:** measured in a 266-repository sample, plus 21 interviews
- **Recheck by:** 2027-06-26

## Disputed

### WF5. Should the agent write tests first?

| | For | Against |
| --- | --- | --- |
| Source | S44 (updated 2026-02-23), S41 (2026-05-17) | S39 (modified 2026-08-10) |
| Finding | Failing tests first catch broken and unneeded code. In S41, acceptance tests with feedback raised scores by 34 to 48 points on one web app benchmark. | No clear quality gain, and about 3 to 8.5 times the tokens |
| Weakness | S44 is opinion. S41 tests a full feedback system, not only test order. | Exploratory: five batches, mostly two runs per condition, judged by a model |

- **Our reading:** the evidence supports giving the agent tests to run. It does not settle whether the agent must write them first.
- **Recheck by:** 2027-03-26

For Andrej Karpathy's view of specs, small steps and review, see [Karpathy's practices](karpathy.md).

## Gaps

- No controlled comparison of planning first against starting directly was found.
