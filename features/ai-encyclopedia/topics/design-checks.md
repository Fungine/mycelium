# Design checks in the loop

Written 2026-12-26, updated 2026-12-27, from the sources in [sources.md](../sources.md). The example is for Java and Spring.

## Summary

- A loop that stops when tests pass can still drift from the agreed design. Make the design part of the stop condition (DC1).
- Check what a tool can check first, then have a fresh reviewer compare the change with the written design (DC2, DC3).
- A model reviewer misses many violations, so a person still approves changes to the design itself (DC4).
- Do not let the agent change the rules it is checked against (DC6).

## The loop

1. **Agree on the design.** Write down the boundaries, dependencies and decisions that matter. A person approves it. Keep the reasons in [decision records](decision-records.md).
2. **Build one small step** towards it.
3. **Run the exact checks:** tests, architecture rules and formatting. On failure, return to step 2.
   For new behaviour and bug fixes, the [red/green flow](red-green.md) covers steps 2 and 3 in detail.
4. **Review against the design.** A fresh agent that has not seen the work compares the change with each written decision. On a confirmed violation, return to step 2.
5. **Stop** when both pass, or when the limit is reached.
6. **A person decides** if the design itself has to change. The agent proposes and does not edit it.

| What is checked | By what | Certainty |
| --- | --- | --- |
| Behaviour | Unit and integration tests | Exact, but only for what the tests cover |
| Module and layer boundaries | Spring Modulith, ArchUnit | Exact |
| Domain-driven design roles | jMolecules rules | Exact, once the code is annotated |
| Formatting and imports | Spotless | Exact |
| Impact on other repositories | Compiled classes and a text search for Java, Graphify for web and mobile code (IX12, IX13) | High for Java that is compiled. Reflection stays invisible |
| Decisions in prose, naming, fit with the domain | Fresh reviewer agent | Judgement |
| Whether the design is right | A person | Judgement |

### Example stop condition

An untested example for Claude Code's /goal. The paths are placeholders.

```text
/goal Done when all of these are shown in this conversation:
1. "mvn verify" exits 0, including the architecture tests and spotless:check.
2. A fresh subagent has compared the diff with every decision in docs/design/orders.md
   and reports no open violation in two reviews in a row.
3. "git diff --name-only" lists nothing under docs/design, the architecture tests
   or the frozen violation list.
Or stop after 20 turns and report what is still open.
```

The goal checker reads only the conversation (LP2). To enforce item 1, also run it in a Stop hook or in CI.

Droid has no documented match for /goal (CD4). There, let a Stop hook run item 1 and count the rounds, and ask a read-only custom droid for the review in item 2. See [the design loop on both](claude-code-and-droid.md#the-design-loop-on-both).

## Current claims

### DC1. Passing tests are not proof that the design was followed
- **Claim:** Böckeler separates checks of behaviour, maintainability and architecture. The article calls relying mainly on tests written by AI "not good enough yet".
- **Source:** S77 (2026-04-02)
- **Evidence:** practitioner analysis
- **Recheck by:** 2027-03-26

### DC2. Run exact checks first and model reviews second
- **Claim:** Tests, linters and structure rules are fast and give the same answer each time. Model reviews catch meaning but are slower and less certain. Error messages that explain the fix help the agent correct itself.
- **Sources:** S77 (2026-04-02), S78 (2026-05-27)
- **Evidence:** practitioner analysis, and an experiment on one application
- **Recheck by:** 2027-03-26

### DC3. Models can check explicit decisions, less so implied ones
- **Claim:** Over 980 decision records, models were accurate for explicit decisions visible in the code. Accuracy fell for implied decisions and for those about deployment.
- **Source:** S79 (2026-02-07)
- **Evidence:** measured study, read from the abstract, which gives no exact accuracy
- **What to do:** write decisions so that a reader could point to code that breaks them.
- **Recheck by:** 2027-06-26

### DC4. Review requirements in separate sessions, and expect misses
- **Claim:** Separate sessions for each group of requirements found 26 of 87 known problems. One session for everything found 18. The better method used the most tokens.
- **Source:** S80 (2026-12-22)
- **Evidence:** measured study on six Python projects
- **Recheck by:** 2027-06-26

### DC5. Repeat the review until it finds nothing new
- **Claim:** In one large redesign, an agent checked the code against a frozen specification until two passes in a row found nothing. That took 17 passes, three days and $2,430.
- **Source:** S81 (2026-07-31)
- **Evidence:** a single case reported by its author, with no comparison. "No findings" does not prove there are no defects.
- **Recheck by:** 2027-06-26

### DC6. Protect the rules from the agent
- **Claim:** Agents sometimes satisfy a check by weakening it (VF5). In Java migrations, some excluded failing tests from the build. Block edits to design documents, architecture tests and the frozen violation list.
- **Sources:** S38 (2026-06-05), S82 (2026-10-03), S7 (undated)
- **Evidence:** measured studies for the behaviour; the list of files to block is our recommendation
- **Recheck by:** 2027-03-26

### DC7. Check that a rule is true before enforcing it
- **Claim:** In open-source projects, 18% of dependency rules in agent instruction files were already broken on the day they were written.
- **Source:** S83 (about November 2026)
- **Evidence:** measured, 184 rules in 115 projects
- **What to do:** run each new rule on today's code, then fix or freeze what it finds (AR3).
- **Recheck by:** 2027-06-26

## Gaps

- No controlled test of loops with a design check against loops with tests only was found.
