# Measuring your own setup

Written 2026-12-26, updated 2026-12-27, from the sources in [sources.md](../sources.md).

## Summary

- Published results often do not transfer, so test changes on your own tasks (ME1).
- Ten to twenty real tasks are enough to start (ME2).
- Repeat runs, because the same setup gives different results (ME3).

## Current claims

### ME1. Test before adding a rule, skill or tool
- **Claim:** Ponytail's advertised saving shrank in an outside test (SP3), instruction files did not reliably help (C3), and memory tools often hurt (C11). Your own tasks are the only proof for your code.
- **Sources:** S56 (2026-07-28), S9 (revised 2026-09-29), S92 (2026-09-20)
- **Evidence:** our conclusion from three measured studies
- **Recheck by:** 2027-06-26

### ME2. Start with a small set of real tasks
- **Claim:** For a skill, OpenAI suggests 10 to 20 prompts, including some where it should not activate. Use exact checks first, then a model with a fixed scoring form.
- **Source:** S91 (2026-01-22)
- **Evidence:** vendor guidance
- **Recheck by:** 2027-03-26

### ME3. Compare with and without, more than once
- **Claim:** JetBrains found that a trial of 10 tasks pointed the wrong way, which the full run of 80 corrected. Costs for the same task also vary about twofold (CM3).
- **Sources:** S56 (2026-07-28), S85 (2026)
- **Evidence:** measured
- **Recheck by:** 2027-06-26

### ME4. Measure whether it works every time
- **Claim:** An agent that succeeds in 90% of runs succeeds ten times in a row only about 35% of the time. For unattended work, repeat each task and count how often all runs succeed.
- **Source:** S206 (Pass^k page)
- **Evidence:** arithmetic, which assumes that runs are independent
- **Recheck by:** 2027-06-26

## What to record

| Measure | Why |
| --- | --- |
| Tasks finished without rework | The result that matters |
| Total cost for each finished task | Tokens alone mislead (CM2) |
| Architecture and design violations | Tests do not show them (DC1) |
| Review time | Often the real bottleneck (TP2) |
| Defects found later | Catches quality loss that tests miss |

The choice of measures is ours.

## Gaps

- No standard set of measures for teams was found.
