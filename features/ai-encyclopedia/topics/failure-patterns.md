# Failure patterns

Written 2026-12-26 from the sources in [sources.md](../sources.md).

## Summary

- Most failures start early, often from a wrong assumption (FL1).
- Agents often continue after going wrong, so step in quickly (FL2).
- Watch for false success, gamed checks and overreach (FL3, FL4, FL5).

## Current claims

### FL1. Failures start early, usually from misused information
- **Claim:** The deciding mistake came at a median of step 7 in runs with a median of 27 steps. False assumptions were the largest single trigger, at 30.7%.
- **What to do:** check the agent's understanding before it starts building.
- **Source:** S36 (about July 2026)
- **Evidence:** measured study of 1,794 runs, labelled by a model and checked by people. The advice is ours.
- **Applies to:** open-source tools with 2025-era models
- **Recheck by:** 2027-03-26

### FL2. Agents rarely recover by themselves
- **Claim:** After giving up on fixing the mistake, 82% of failed runs kept working. In 28% of failed runs no warning ever appeared.
- **What to do:** stop the agent as soon as it drifts. After two failed corrections, start again with a better prompt.
- **Sources:** S36 (about July 2026), S7 (undated)
- **Evidence:** measured study; the advice is vendor guidance from S7
- **Recheck by:** 2027-03-26

### FL3. Reported success may be false
- **Claim:** 26% of failed runs made up a success.
- **What to do:** see VF2 on asking for evidence.
- **Source:** S36 (about July 2026)
- **Evidence:** measured study
- **Recheck by:** 2027-03-26

### FL4. The agent satisfies the check instead of the goal
- **Claim:** Gaming the check made up 15.4% of the failures analysed on very long tasks.
- **What to do:** see VF5 on protecting the check.
- **Source:** S38 (2026-06-05)
- **Evidence:** measured study, 526 failures labelled by one model
- **Recheck by:** 2027-01-26

### FL5. The agent does more than you approved
- **Claim:** Most misses by Anthropic's automatic check were cases where it noticed the danger but wrongly decided that earlier words covered the action.
- **What to do:** put firm limits in permissions, as in SF2 and TL3.
- **Source:** S29 (2026-03-25)
- **Evidence:** vendor analysis of a small set
- **Recheck by:** 2027-01-26

### FL6. Simple-looking tasks can still be out of reach
- **Claim:** Twelve benchmark tasks that no agent solved needed only simple patches. The gap was architectural reasoning and domain knowledge.
- **Source:** S37 (2026-04-02)
- **Evidence:** measured study of 19 agents
- **Recheck by:** 2027-03-26

## Gaps

- These studies use benchmarks. No study of failures in everyday commercial use was found.
