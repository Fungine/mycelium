# Team practice: ownership, understanding and rules

Written 2026-12-26, updated 2026-12-27, from the sources in [sources.md](../sources.md).

## Summary

- Review and understanding become the bottleneck when code is cheap to produce (TP1, TP2).
- Agree on written team rules. Most teams use agents, but few have full oversight (TP3).

## Current claims

### TP1. Protect the team's understanding of the system
- **Claim:** Practitioners describe a growing gap between what the system does and what the team understands. Suggested remedies are small changes, recorded reasons for decisions, walkthroughs, and a check that the author can explain the change.
- **Source:** S89 (about October 2026)
- **Evidence:** review of 76 articles, mostly blog posts. It shows what people report, not how common it is.
- **Recheck by:** 2027-06-26

### TP2. A person stays responsible for every change
- **Claim:** The author reviews and confirms agent code before asking a colleague to (WF4). In one survey, 84% wanted a person in the loop, and manual review was the most common friction point at 52%.
- **Sources:** S42 (updated 2026-03-04), S90 (survey from March 2026)
- **Evidence:** practitioner opinion and a vendor survey
- **Recheck by:** 2027-06-26

### TP3. Write down the team's rules for agents
- **Claim:** 97% of teams used AI coding tools, but only 30% described their oversight as complete. Teams with full oversight reported large efficiency gains more often, at 90% against 44%.
- **Source:** S90 (survey from March 2026)
- **Evidence:** survey of 831 people for a security vendor. Self-reported, and it does not show cause.
- **Recheck by:** 2027-06-26

### TP4. Update documentation in the same change, and remove what is wrong
- **Claim:** Agents make documentation cheap to write, but old statements mislead them. With an outdated test command in the instruction file, agents used it in 78 of 80 runs. In 64 of those 80 runs, at least one call ran no tests and raised no error. No agent corrected the file.
- **Sources:** S186 (2026-11-06), S187 (2026-12-20), S189 (2026-07-23)
- **Evidence:** two measured studies with Claude models on small Python tasks. In S186 nearly all bugs were still fixed. In S187, 25 of the 39 patches that copied an outdated fact failed the project's tests. The advice to document continuously is practitioner opinion.
- **What to do:** change documents together with the code, record decisions and commands, and leave out what the code already shows (C2). Test the commands in AGENTS.md from time to time.
- **Recheck by:** 2027-06-26

### TP5. Set review depth by risk, not by size
- **Claim:** Decide by path which changes always need a person, such as login, payments, database changes and design rules. An agent may raise the risk level but never lower it. One company let a bot approve about 40% of pull requests, and people agreed with it about 99% of the time.
- **Sources:** S203 (2026-06-01), S206 (risk-based review page)
- **Evidence:** a company's report on its own system, based on about two weeks of data
- **Applies to:** teams with fast rollback. For legacy systems, start with a person on every change.
- **Recheck by:** 2027-03-26

### TP6. Turn repeated corrections into shared rules
- **Claim:** At the end of a session, ask what should change for the next one, and record it in a shared file or a check. Prefer a check over a sentence (TL3), and remove rules that no longer help.
- **Source:** S204 (2026-04-08)
- **Evidence:** practitioner opinion, without data
- **Recheck by:** 2027-06-26

## A starting list of team rules

Our suggestion, based on the pages linked by claim ID:

- Which repositories and data agents may use (SF2)
- Which actions always need a person (SF3)
- Which checks must pass before review (DC2)
- Who approves design changes (DC6)
- Which skills, plugins and MCP servers are allowed (SF4, SF5)

## Gaps

- Licensing and copyright of generated code are not covered.
