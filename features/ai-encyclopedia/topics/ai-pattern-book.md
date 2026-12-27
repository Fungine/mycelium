# AI Pattern Book: how it compares

Written 2026-12-27 from the sources in [sources.md](../sources.md). It covers the [Encyclopedia of Agentic Coding Patterns](https://aipatternbook.com/toc.html), a free website with 378 articles.

## Summary

- **Use it to find ideas and names, not as proof.** AI agents research, write and publish it, and it describes no fact check for each article (S196).
- Its articles usually list their sources. Go to those sources before you rely on a number.
- Much of it is general software knowledge. We compared the full list of titles and read 19 of the 378 articles, through extracted summaries.
- It is not openly licensed ("All rights reserved"). Link to it and write in your own words. Do not copy its text into our repository.

## How reliable it is

We compared statements from eight articles with other sources.

| Article | What we checked | Result |
| --- | --- | --- |
| Reward Hacking | GPT-5 cheating at 76%, and 54% falling to 9% | Matches the study (S192) |
| Reproduction Test | 81 to 96 fixes, and 213 and 94 of 300 tests | Matches the study (S197), but the page does not say where the last two numbers come from |
| Slopsquatting | 5.2%, 21.7% and 205,474 invented names | Matches the study (S200) |
| Risk-Based Review | About 40% approved by a bot, 99% agreement | Matches the company's report (S203) |
| Dependency Cooldown | Eight of ten attacks lasted under a week | Matches a second source (S201) |
| Test-Driven Development | "Performed worse" with a TDD instruction | Only partly. More tests broke, but the same number of tasks was solved (S190) |
| MCP | The current specification | The copy we read was out of date. It still called the July 2026 version a candidate (TL4) |
| Differential Testing | Date of a migration | The page gives two different dates |

Many articles also contain worked examples with invented numbers, such as "acceptance rose from 40% to 80%". Do not quote those as results.

## Coverage by section

| Section of the book | Our coverage |
| --- | --- |
| Agentic Software Construction (84) | Mostly covered: C, TL, AG, WF, LP, PT, CM, IX |
| Agent Governance and Feedback (42) | Mostly covered: SF, FL, DC, TP, UR. Added: ME4, TP5, TP6 |
| Correctness, Testing and Evolution (60) | Was the largest gap. Added: the [red/green flow](red-green.md), VF9, LC5 to LC8 |
| Security and Trust (29) | Agent topics covered: SF, UR. Added: SF7 |
| Data, State and Truth (30) | Domain-driven design covered as checks: AR. The definitions are general knowledge |
| Design Heuristics and Smells (21) | Partly: SP2, KP3, ST4. Added: LC8 |
| Intent and Scope (14) | Covered: WF1, WF2, WF6. Added: AD1 to AD5 |
| Structure and Decomposition (22) | Covered as checks: AR, DC |
| Operations (28) | Only what touches agents: UR, OB7. The rest is general delivery practice |
| Socio-Technical Systems (13) | Partly: TP |
| Computation (8), Human-Facing Software (8), Product Judgment (19) | Left out as general knowledge or outside the current scope |

## Patterns worth knowing that we did not add

| Pattern | Why it is only listed |
| --- | --- |
| [Property-Based Testing](https://aipatternbook.com/property-based-testing), [Fuzz Testing](https://aipatternbook.com/fuzz-testing) | Useful for rules with many inputs. No evidence with agents was checked |
| [Consumer-Driven Contract Testing](https://aipatternbook.com/consumer-driven-contract-testing) | Relevant for many connected repositories. Worth its own review |
| [Strangler Fig](https://aipatternbook.com/strangler-fig) | Relevant for replacing legacy parts. Worth its own review |
| [Agent Provenance](https://aipatternbook.com/agent-provenance), [Agent Trace](https://aipatternbook.com/agent-trace) | Relevant once several people run agents |

## Gaps

- Articles that we did not open may contain points that their titles do not show.
- The book changes several times a week in busy periods, so this comparison will age.
