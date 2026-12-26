# Evidence: productivity, quality and cost

Written 2026-12-26 from the sources in [sources.md](../sources.md).

## Summary

- Agents clearly raise the amount of code. The gain shrinks by the time software ships (EV1).
- The size of the time saving for an individual developer is unknown (EV2).
- Effects on quality are disputed (EV4).
- Good engineering practice decides how much a team benefits (EV3).

## Current claims

### EV1. More code does not mean as many more releases
- **Claim:** Among more than 100,000 GitHub developers, autonomous agents came with about 180% more commits, but only about 50% more projects and 30% more releases.
- **Source:** S35 (2026)
- **Evidence:** large observational study, matched comparison; read from the abstract page only
- **Recheck by:** 2027-06-26

### EV2. Individual time savings are not reliably measured
- **Claim:** METR found developers 19% slower with AI in early 2025. Later data pointed to a speedup of 18% for returning developers and 4% for new ones, but both ranges include no effect. METR calls the signal unreliable, partly because many developers would not work without AI.
- **Source:** S2 (2026-02-24)
- **Evidence:** controlled experiments with known selection problems
- **Applies to:** tools from 2025
- **Recheck by:** 2027-06-26

### EV3. AI amplifies the engineering practice already there
- **Claim:** DORA found that AI improves throughput, often at the cost of stability when foundations are weak. Version control, small batches and clear internal knowledge are among the conditions that help.
- **Sources:** S31 (2026-01-07), S32 (2026-03-17)
- **Evidence:** survey of nearly 5,000 professionals for the 2025 report, read through two summaries
- **Recheck by:** 2027-06-26

### EV5. Long runs mostly pay for re-reading
- **Claim:** On very long tasks, only about 0.5% of tokens were new model output. Token use varied up to 12 times between tools using the same model.
- **Source:** S38 (2026-06-05)
- **Evidence:** measured study. Cached re-reading is usually billed at a discount, so cost is less lopsided than token counts.
- **Recheck by:** 2027-03-26

## Disputed

### EV4. Do agents lower code quality?

| | S34, Agarwal et al. | S33, Kraishan |
| --- | --- | --- |
| Published | January 2026 | 2026-09-17 |
| Measured | Whole repositories after adopting agents | 37,623 single pull requests, some followed for 90 days |
| Finding | Static-analysis warnings up about 18%, complexity up about 39% | No higher upkeep per changed line than human work. Reverts were lower for Codex and higher for Devin. |
| Weakness | Trends before adoption were not fully comparable | Agents were not randomly assigned, and Claude Code had only 459 pull requests |

- **Our reading:** both can be true. Individual changes may be acceptable while a codebase that grows faster also gets more complex.
- **Applies to:** both use data from 2025, before current models
- **Recheck by:** 2027-06-26

## Outdated

### EV6. "AI makes experienced developers 19% slower"
- **Replaced by:** EV2. The result was real for early-2025 tools, but METR now believes developers are likely faster than that.
- **Source:** S2 (2026-02-24)

## Gaps

- No controlled study using late-2026 tools was found.
