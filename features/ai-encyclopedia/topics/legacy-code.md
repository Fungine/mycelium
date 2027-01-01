# Legacy code and migrations

Written 2026-12-26, updated 2026-12-27, from the sources in [sources.md](../sources.md).

## Summary

- Expect partial success on large Java migrations, and plan for review (LC1, LC2).
- Use exact tools for mechanical changes, and agents for what is left (LC3).
- Compare behaviour before and after, because compiling proves little (LC2).

## Current claims

### LC1. Java version upgrades succeed about half the time at best
- **Claim:** Moving 228 projects from Java 8 to 17, the best agent succeeded on 52.3%. A rule-based tool, OpenRewrite, managed 7% alone.
- **Source:** S82 (2026-10-03)
- **Evidence:** measured study, one run per project
- **Applies to:** 2025 models such as Gemini 2.5 Flash, and mostly libraries built with Maven
- **Recheck by:** 2027-01-26

### LC2. Moving between frameworks is much harder
- **Claim:** Moving applications between Spring, Jakarta EE and Quarkus, the best agent passed 15.3% of tests on small examples and 12.2% on whole applications. One of 204 tasks gave fully equal behaviour. Compiling did not mean the result was correct.
- **Source:** S84 (2026-05-18)
- **Evidence:** measured study with tests written by experts
- **Applies to:** models of early 2026, such as Claude Opus 4.6 and GPT-5.4
- **Recheck by:** 2027-01-26

### LC3. Record current behaviour before changing it
- **Claim:** Capture what the code does now in tests, make mechanical changes with a rule-based tool, then let the agent handle the remaining failures in small steps. Do not accept lower test coverage.
- **Source:** S82 (2026-10-03)
- **Tools:** OpenRewrite's core is open source, but its Spring recipes are not (OS3).
- **Evidence:** our recommendation. The study counted a migration only if all original tests passed and coverage fell by no more than 5 points.
- **Recheck by:** 2027-06-26

### LC4. Legacy systems are harder to guide
- **Claim:** Codebases differ in how well they support automatic checks, and older ones are harder. Add checks step by step, starting with frozen rules (AR3).
- **Source:** S77 (2026-04-02)
- **Evidence:** practitioner analysis
- **Recheck by:** 2027-06-26

### LC5. Use approval tests for large or unclear output
- **Claim:** An approval test stores today's output in a file that a person has checked, and fails when the output changes. Replace dates and random values with fixed text, and keep each file small enough to read. The agent may propose a new approved file, but only a person accepts it.
- **Source:** S206 (approval testing page)
- **Tool:** [ApprovalTests.Java](https://github.com/approvals/ApprovalTests.Java), Apache 2.0, not yet tried here
- **Evidence:** long-standing practice, described in a secondary source. It shows that output has not changed, not that it is right.
- **Recheck by:** 2027-06-26

### LC6. Compare old and new code on the same real inputs
- **Claim:** When Anthropic moved an API from Python to Rust, about 700 existing tests were not enough. The team ran requests through both versions, compared the results, and let agents work on the differences.
- **Sources:** S205 (2026-11-25), S206 (differential testing page)
- **Evidence:** one company's report, read in a news article
- **Careful:** do not let the comparison send real mail, payments or messages. Keep the comparison rules away from the agent.
- **Recheck by:** 2027-06-26

### LC7. Change shared interfaces in three steps
- **Claim:** Add the new form, move the callers, then remove the old form. Give the agent each step as a separate task. The code index can show which callers are left (IX12).
- **Source:** S206 (parallel change page)
- **Evidence:** established practice. The use of the index is our suggestion.
- **Recheck by:** 2027-06-26

### LC8. Start where the code is complex and changes often
- **Claim:** Rank files by number of recent commits and by size or complexity, and read the top few before planning a refactoring. Leave out bots, mass formatting and generated files.
- **Source:** S206 (hotspot analysis page)
- **Evidence:** established practice, described in a secondary source. A plain Git log is enough to start.
- **Recheck by:** 2027-06-26

## Gaps

- No study on an estate of many connected repositories was found. mycelium's code index is aimed at that case.
