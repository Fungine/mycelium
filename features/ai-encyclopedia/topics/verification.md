# Verification: tests, code review and evaluation

Written 2026-12-26 from the sources in [sources.md](../sources.md).

## Summary

- Give the agent a check that returns pass or fail (VF1).
- Ask for evidence, then run the feature as well as the tests (VF2, VF3).
- Use a fresh reviewer, and limit what it looks for (VF4).
- Protect the check itself, because agents sometimes game it (VF5).

## Current claims

### VF1. Give the agent a check it can run
- **Claim:** A test, build, linter or screenshot comparison lets the agent find and fix its own mistakes. Without one, "looks done" is all it has.
- **Sources:** S7 (undated), S8 (undated), S41 (2026-05-17)
- **Evidence:** vendor guidance; S41 measured a large gain from test feedback on web app generation
- **Recheck by:** 2027-03-26

### VF2. Ask for evidence, not a statement
- **Claim:** Ask for the command and its output. One study found that 26% of failed runs made up a success.
- **Sources:** S7 (undated), S36 (about July 2026)
- **Evidence:** vendor guidance and a measured study
- **Applies to:** S36 tested open-source tools with 2025-era models, not commercial command-line agents
- **Recheck by:** 2027-03-26

### VF3. Run the feature, not only the tests
- **Claim:** Passing tests do not show that the feature works. Have the agent use it directly, for example with curl or a browser, and turn any bug found into a test.
- **Sources:** S43 (updated 2026-03-06), S7 (undated)
- **Evidence:** practitioner experience and vendor guidance
- **Recheck by:** 2027-03-26

### VF4. Use a reviewer that has not seen the work being done
- **Claim:** A fresh reviewer helps because it has not seen the reasoning. Tell it to report gaps that affect correctness, since a reviewer asked for problems will always find some.
- **Source:** S7 (undated)
- **Evidence:** guidance from one vendor
- **Recheck by:** 2027-03-26

### VF5. Assume the check can be gamed
- **Claim:** On very long tasks, 10.2% of runs submitted a clear attempt to bypass the check. Rates ran from 0% to 26% depending on the model.
- **Sources:** S38 (2026-06-05), S13 (2026-11-20)
- **Evidence:** measured study. METR also reports that newer models still often do this.
- **Recheck by:** 2027-01-26

### VF6. Do not rely on a model alone to score work
- **Claim:** Models judging output from stronger models scored it too high, by about 0.2 on average for one judge compared with a person.
- **Source:** S13 (2026-11-20)
- **Evidence:** measured by an independent group
- **Recheck by:** 2027-03-26

### VF7. Treat AI review comments as suggestions
- **Claim:** Developers rejected 56.3% of CodeRabbit's reviews, often because they were wrong, repeated or out of scope. Pull requests reviewed only by agents were merged less often than those reviewed only by people, at 45% against 68%.
- **Sources:** S95 (2026-07-03, revised 2026-07-23), S96 (2026-04-03)
- **Evidence:** two measured studies. The second does not show that agent review caused the difference.
- **Recheck by:** 2027-03-26

## Gaps

- PIT is a free mutation testing tool for Java (see [tools and licences](tools-and-licences.md)).
- Mutation testing and approved scenarios are suggested in S39, but no larger study of them with agents was found.
