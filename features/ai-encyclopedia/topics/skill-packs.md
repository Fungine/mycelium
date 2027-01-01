# Skill packs: Superpowers, Ponytail and others

Written 2026-12-26, updated 2027-01-01, from the sources in [sources.md](../sources.md). General advice on skills is in [tools-and-extensions.md](tools-and-extensions.md).

## Summary

- Superpowers adds a full working method. Ponytail pushes the agent to write less code. They solve different problems (SP1, SP2).
- Ponytail has one outside test, which found smaller gains than its author advertised (SP3).
- In the first outside test of Superpowers, it solved no more issues and nearly doubled time and cost (SP6).

## Comparison

| Pack | What it adds | Evidence found | Source |
| --- | --- | --- | --- |
| Superpowers | Brainstorm, plan, build with subagents and tests first, review | The project's own tests, and one outside test | S53, S54, S212 |
| Ponytail | Rules to write only what the task needs, plus review and audit commands | One outside test, and the author's benchmark | S55, S56 |
| GitHub Spec Kit | Specs, plans and tasks before code | Studied as part of S40 | S57 |
| OpenSpec | A proposal, spec and task list for each change | Studied as part of S40 | S57 |
| BMAD Method | Scoping first, then a light spec or fuller plan | None found | S57 |
| Compound Engineering | Plan, work, review, then save lessons | None found | S57 |
| gstack | Product decisions, engineering review, browser testing and shipping | None found | S57 |

## Current claims

### SP1. Superpowers is a working method, not a single skill
- **Claim:** It leads the agent through questions, an approved design, a written plan, subagent work with tests first, and a fresh review. Version 7.1.0 lets small fixes skip the design document and plan.
- **Sources:** S53 (2026-12-11), S54 (2026-05-01, updated 2026-10-09)
- **Evidence:** project documentation and a practitioner review
- **Recheck by:** 2027-01-26

### SP2. Ponytail targets over-building
- **Claim:** It tells the agent to write only what the task needs while keeping validation, error handling, security and accessibility. The current major version is 5.
- **Source:** S55 (page copy from 2026-12-09)
- **Evidence:** project documentation
- **Recheck by:** 2027-01-26

### SP4. One of Superpowers' core rules rests on disputed evidence
- **Claim:** It insists on writing a failing test first. Whether that improves agent work is unsettled, as WF5 explains.
- **Sources:** S54 (2026-05-01, updated 2026-10-09), S39 (modified 2026-08-10)
- **Evidence:** our comparison of two sources. S39 did not test Superpowers itself.
- **Recheck by:** 2027-03-26

### SP5. Add one pack at a time and measure it on your own work
- **Claim:** Packs load instructions into sessions and may give conflicting rules. Compare cost, rework and defects with and without one before keeping it. Read the files first, as SF5 advises.
- **Sources:** S25 (2026-02-13, revised 2026-06-14), S56 (2026-07-28)
- **Evidence:** our recommendation. S25 found that smaller skill sets did better, and S56 shows results depend on the task.
- **Recheck by:** 2027-03-26

### SP6. Superpowers did not solve more issues in an outside test
- **Claim:** The average solve rate was 53.8% without it and 52.3% with it, which is no clear difference. Time for each attempt rose 92%, and estimated cost rose 87%. One of the models clearly did worse.
- **Source:** S212 (2026-12-12)
- **Evidence:** measured on 42 issues with five attempts each way. The author works at OpenAI.
- **Watch out for:** articles that retell this test give other figures. Ours are from the author's own page.
- **Applies to:** Codex only. Claude Code and Droid were not tested. It measured solved issues, not whether plans and reviews help people.
- **What to do:** use it where you want its plans and reviews, not to get more issues solved (SP5).
- **Recheck by:** 2027-03-31

## Disputed

### SP3. How much does Ponytail save?

| | S55, the author | S56, JetBrains |
| --- | --- | --- |
| Version | 5 | 4.8.4 |
| Model | Opus 5.5 | Sonnet 5 |
| Tasks | 39, on one web application | 80, mostly data and analysis |
| Code written | 53% less | about 15% less, not statistically significant |
| Cost | 26% lower | about 10% lower |
| Quality | Reports better test coverage | No detectable difference |

- **Our reading:** expect a modest saving, larger where the agent tends to over-build. The version, model and tasks all differ, so version 5 has not been independently confirmed or refuted.
- **Detail:** In S56 the skill never activated by itself in 10 sessions. It needed the plugin's start-up hook.
- **Recheck by:** 2027-01-26

## Gaps

- No head-to-head test of these packs was found.
