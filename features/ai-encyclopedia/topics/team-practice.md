# Team practice: ownership, understanding and rules

Written 2026-12-26 from the sources in [sources.md](../sources.md).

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

## A starting list of team rules

Our suggestion, based on the pages linked by claim ID:

- Which repositories and data agents may use (SF2)
- Which actions always need a person (SF3)
- Which checks must pass before review (DC2)
- Who approves design changes (DC6)
- Which skills, plugins and MCP servers are allowed (SF4, SF5)

## Gaps

- Licensing and copyright of generated code are not covered.
