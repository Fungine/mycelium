# Workflows: explore, plan, implement, review

Written 2026-12-26, updated 2026-12-27, from the sources in [sources.md](../sources.md).

## Summary

- Give a specific request, and settle open questions in a short written spec for larger work (WF1, WF2).
- Let the agent read before it edits (WF3).
- Keep changes small and review them yourself before asking anyone else to (WF4).
- Writing tests first is disputed. Having tests to run is not (WF5).
- Read plans before approving them, and let the agent ask about gaps (WF7, WF8).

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

### WF7. Read the plan before you approve it
- **Claim:** Check assumptions, files to change, boundaries and missing steps. In interviews, five of ten practitioners had accepted plans they did not fully understand. In a small trial, a tool for commenting on parts of the plan led to 31 of 33 agreed points being followed, against 11 of 18 in normal plan mode. Review took 18.0 minutes instead of 8.2.
- **Sources:** S179 (about November 2026), S180 (2026-08-07), S189 (2026-07-23)
- **Evidence:** one trial with 16 people and two tasks, using Claude Code and Codex. S180 measured four models on bug fixes: having no plan lowered success, but a poor plan was worse than none.
- **What to do:** ask for a plan short enough to read in full, and reject vague steps. Say which tests will prove each point.
- **Recheck by:** 2027-06-26

### WF8. Missing details cost success, so let the agent ask
- **Claim:** An agent solved 70.8% of tasks with the full description, 54.8% when details were removed, and 69.4% when it could ask about the gaps.
- **Source:** S181 (2026-03-27)
- **Evidence:** measured on 500 Python tasks with Claude Sonnet 4.5. A model played the user and answered every question, which real people may not do.
- **What to do:** state the expected result and the limits, split large requests, and tell the agent to ask when something is unclear.
- **Recheck by:** 2027-03-26

### WF9. Retest prompt tricks when the model changes
- **Claim:** Adding examples to the prompt helped some newer models and hurt others. The change between versions ranged from 7.9 points better to 7.4 points worse.
- **Source:** S182 (2026-08-25)
- **Evidence:** measured on 195 small Python tasks with single prompts and older models, not with coding agents
- **What to do:** pointing to a good example in your own code is still reasonable advice. Do not assume that a general prompt template keeps working.
- **Recheck by:** 2027-03-26

### WF10. When results are poor, check the task before changing the model
- **Claim:** Ask whether the agent had the facts, whether the goal was clear, whether the task was small enough, and whether a tool could have caught the error.
- **Source:** S189 (2026-07-23)
- **Evidence:** practitioner opinion, supported in part by WF8. The article adds that a better workflow usually beats a better model. We found no test of that, and ST5 shows that the model matters a lot.
- **Recheck by:** 2027-06-26

## Disputed

### WF5. Should the agent write tests first?

| | For | Against |
| --- | --- | --- |
| Source | S44 (updated 2026-02-23), S41 (2026-05-17) | S39 (modified 2026-08-10) |
| Finding | Failing tests first catch broken and unneeded code. In S41, acceptance tests with feedback raised scores by 34 to 48 points on one web app benchmark. | No clear quality gain, and about 3 to 8.5 times the tokens |
| Weakness | S44 is opinion. S41 tests a full feedback system, not only test order. | Exploratory: five batches, mostly two runs per condition, judged by a model |

- **Our reading:** the evidence supports giving the agent tests to run. It does not settle whether the agent must write them first. The [red/green flow](red-green.md) therefore checks proof at each step, not only the order.
- **More evidence:** a TDD instruction alone did not raise success (RG1), and tests written by people worked much better than generated ones (RG5).
- **Recheck by:** 2027-03-26

For Andrej Karpathy's view of specs, small steps and review, see [Karpathy's practices](karpathy.md).

## Gaps

- S180 compared runs with and without a plan on bug fixes only. No such comparison was found for new features or Java.
