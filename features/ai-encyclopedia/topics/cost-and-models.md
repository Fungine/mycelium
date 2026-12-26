# Cost and model choice

Written 2026-12-26 from the sources in [sources.md](../sources.md). Prices are left out because they change quickly.

## Summary

- Most of the bill comes from re-reading context, so keep conversations short and the cache warm (CM1, CM2).
- More tokens do not reliably give better results (CM3).
- Measure total cost for each finished task, not tokens for each call (CM2).

## Current claims

### CM1. Caching and input decide the cost
- **Claim:** Input outnumbered output by more than 100 to 1. Without cache discounts, one model would have cost about 5.5 times as much.
- **Source:** S85 (2026)
- **Evidence:** measured over 34,000 runs
- **Applies to:** benchmark tasks, which are mostly small
- **Recheck by:** 2027-03-26

### CM2. Tools that shrink output may not save money
- **Claim:** One setup cut tool output by 38.4% but raised the bill by 6.8%, because the agent needed extra steps. Cache traffic made up about 80% of cost.
- **Source:** S86 (July 2026)
- **Evidence:** measured with Claude Code at July 2026 prices. A test on Codex gave a different result, so it depends on the setup. OB3 has a second study that points the same way.
- **Recheck by:** 2027-01-26

### CM3. Cost varies a lot for the same task
- **Claim:** The most expensive successful run usually cost about twice the cheapest. Higher use did not reliably improve accuracy, and a simpler tool used 79% fewer tokens at similar accuracy.
- **Source:** S85 (2026)
- **Evidence:** measured study
- **What to do:** set a limit on turns or spending for each run.
- **Recheck by:** 2027-03-26

### CM4. Match the model and effort to the task
- **Claim:** Use a smaller model for simple jobs such as collecting files, and raise the effort setting for hard ones. Writing "think hard" in the prompt is not the main control.
- **Sources:** S7 (undated), S49 (2026-06-30)
- **Evidence:** vendor guidance
- **Applies to:** Claude Code
- **Recheck by:** 2027-01-26

## Gaps

- We have not compared subscription plans or current prices.
