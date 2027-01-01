# Current state: tools, models and what they handle reliably

Written 2026-12-26, updated 2027-01-01, from the sources in [sources.md](../sources.md). This page dates fastest.

## Summary

- The main vendors shipped new default coding models in December 2026 (ST1).
- Agents can now complete some checkable tasks that would take a person more than a day, but results are weaker where success needs judgement (ST2).
- Very long projects still mostly fail (ST3).
- Public benchmark scores are a poor basis for choosing a tool (ST4).

## Current claims

### ST1. Default models changed in December 2026
- **Claim:** GPT-6.3 Astra became the default in Codex CLI 0.177.3 on 2026-12-11. Claude Opus 5.6 and Sonnet 5.6 were released on 2026-12-21 and are the Claude Code defaults on most plans from version 2.1.354. On Enterprise plans they are off until an admin turns them on.
- **Sources:** S18 (2026-12-21), S19 (2026-12-11), S20 (2026-12-25), S47 (data to 2026-12-26), S221 (2026-12-21)
- **Evidence:** vendor announcements and changelogs
- **Recheck by:** 2027-01-26

### ST2. Agents do best where results can be checked automatically
- **Claim:** METR puts current public frontier models at a time horizon of up to 27 hours on its verifiable tasks, doubling about every 3.6 months (95% interval 2.1 to 4.9). Results were weaker on tasks that need judgement.
- **Sources:** S13 (2026-11-20), S14 (updated 2026-09-08)
- **Evidence:** measured by an independent group. METR calls the time estimates behind the new tasks "quite speculative".
- **Applies to:** the hours describe how long a skilled person would need, not how long the agent runs, and do not mean every task of that length succeeds
- **Recheck by:** 2027-01-26

### ST3. Very long software projects mostly fail
- **Claim:** On 20 tasks estimated at 40 to 400 expert hours, none of 13 agent and model combinations passed more than 30% of attempts.
- **Source:** S38 (2026-06-05)
- **Evidence:** measured study
- **Applies to:** mid-2026 models such as Claude Opus 4.8 and GPT-5.5, since replaced
- **Recheck by:** 2027-01-26

### ST4. Do not choose a tool from public benchmark scores alone
- **Claim:** OpenAI stopped reporting SWE-bench Verified because of flawed tests and training contamination. Its suggested replacement, SWE-bench Pro, was later rated flawed by Epoch AI. In one retest, blocking shortcuts cut a model's score from 78.8% to 57.3%.
- **Sources:** S15 (2026-02-23), S17 (2026-09-01), S16 (about September 2026)
- **Evidence:** audits and one measured retest
- **Recheck by:** 2027-03-26

### ST5. The model matters more than the tool around it
- **Claim:** Across 19 agents, those sharing a model agreed on far more tasks than those sharing a framework, and the gap between frameworks shrank with newer models.
- **Source:** S37 (2026-04-02)
- **Evidence:** measured study of 9,374 runs on 500 tasks
- **Recheck by:** 2027-03-26

## Outdated

### ST6. "Use SWE-bench Pro instead of SWE-bench Verified"
- **Replaced by:** ST4. OpenAI recommended this in February 2026, but by July it estimated that 30% of SWE-bench Pro tasks were broken.
- **Sources:** S15 (2026-02-23), S17 (2026-09-01)

## Gaps

- Prices and features are not compared across tools. The Cursor changelog copy we could read ends on 2026-10-20 (S46).
- We found vendor scores for the newest models (S18) but did not record them as claims, because no independent check was found.
