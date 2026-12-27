# Articles checked against this knowledge base

Written 2026-12-27 from the sources in [sources.md](../sources.md). When an article is suggested, this page records which of its points we already had, which we added, and which lack support.

## Agentic coding best practices, eagerworks

Source: S189, by Agustín Sánchez, published 2026-07-23. It is a practitioner's article. Apart from links to tools, it cites no studies.

"Before" shows the state of this knowledge base before the review. Every point is now covered.

| Point in the article | Before | Where it is now |
| --- | --- | --- |
| 1. Start with a plan, and skip it for trivial changes | Covered | WF2 |
| 1. Review the plan before approving it | Missing | WF7, added |
| 2. Choose the model for each task and stage | Covered | CM4, PT5 |
| 3. Start fresh conversations, and compact when needed | Covered | C5, C7, C8 |
| 3. Use long-term memory for recurring facts | Covered, with a warning | C11: most memory systems tested did not help |
| 4. Use Git worktrees for independent tasks | Covered | AG1, AG5, PT4 |
| 4. Use setup and cleanup scripts for each worktree | Missing | PT4, extended |
| 5. Use skills, and review public ones before installing | Covered | TL2, TL5, SF5 |
| 6. Connect MCP servers only where they help | Covered | TL1, SF4. The context cost is now lower than the article says (OB2) |
| 7. Use command-line tools and APIs for routine work | Covered | TL1 |
| 8. Use linters, type checkers and formatters | Covered | DC2, FM1, AR2. The article names TypeScript tools, and our pages name Java ones |
| 9. Let the agent run tests that are fast and clear | Covered | VF1, PT3, OB8 |
| 9. Write tests before the code when possible | Covered, disputed | WF5, and since then a [red/green flow](red-green.md) |
| 9. Review tests written by the agent | Partly | VF8, added |
| 10. Update documentation continuously | Partly | TP4, added |
| 11. State the result, the limits and the constraints | Covered | WF1 |
| 11. Split the work and remove ambiguity | Partly | WF8, added |
| 11. Give examples, and revisit prompts when models change | Missing | WF9, added |
| 12. Automate loops, and keep judgement with people | Covered | LP1, LP3, DC1 |
| 13. Check the workflow before blaming the model | Missing | WF10, added |
| 14. Keep technical debt under control | Covered | EV3, EV4, TP1 |

## Points to treat with care

- **"Improving the workflow usually beats switching models."** No source is given, and we found no test of it (WF10).
- **Long-term memory.** The evidence we have is mostly negative (C11).
- **Tests before code.** Studies disagree (WF5).
