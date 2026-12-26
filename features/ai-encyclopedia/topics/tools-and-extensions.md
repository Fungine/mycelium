# Tools and extensions: MCP, skills and hooks

Written 2026-12-26 from the sources in [sources.md](../sources.md).

## Summary

- Use a command-line tool where one exists, and MCP where it does not (TL1).
- Small, well-written skills measurably help (TL2).
- Use hooks for rules that must never be broken (TL3).
- MCP changed substantially in July 2026, so older setup guides may be wrong (TL4).

## Current claims

### TL1. Connect only the tools you need
- **Claim:** A signed-in command-line tool is usually the easiest route. MCP suits systems without one. Overlapping tools confuse the agent. Idle servers used to fill the context, but both agents now delay loading their tools (OB2).
- **Sources:** S7 (undated), S6 (2025-09-29), S8 (undated)
- **Evidence:** vendor guidance; the preference for command-line tools comes from S7 only
- **Recheck by:** 2027-03-26

### TL2. Small, curated skills improve results
- **Claim:** Curated skills raised the average pass rate from 33.9% to 50.5% over 18 setups. Skills with at most three modules beat larger bundles.
- **Source:** S25 (2026-02-13, revised 2026-06-14)
- **Evidence:** measured study, 87 tasks in 8 fields, not only coding
- **Recheck by:** 2027-06-26

### TL3. Put unbreakable rules in hooks or permissions
- **Claim:** The model may decide that a written instruction does not apply. A command hook or deny rule is enforced by the tool. Preferences with exceptions should stay as written guidance.
- **Sources:** S7 (undated), S106 (undated)
- **Evidence:** vendor documentation
- **Applies to:** Claude Code and Droid. The shells differ on Windows (PL1).
- **Recheck by:** 2027-01-26

### TL4. The current MCP specification is 2026-07-28
- **Claim:** It removes the connection handshake and session header, so each request stands alone. Roots, Sampling, Logging, the older HTTP+SSE transport and Dynamic Client Registration are deprecated but still work.
- **Source:** S21 (2026-07-28)
- **Evidence:** official announcement
- **Recheck by:** 2027-01-26

### TL5. Write a skill after the procedure works by hand
- **Claim:** Get one representative task working, then package it. The description matters most, because it tells the agent when to use the skill.
- **Source:** S8 (undated)
- **Evidence:** guidance from one vendor
- **Recheck by:** 2027-03-26

## Outdated

### TL6. "Capitals and IMPORTANT make the agent obey"
- **Replaced by:** TL3. Current Claude models follow plain wording, and extra emphasis mostly makes them over-apply the rule.
- **Source:** S7 (undated)
- **Applies to:** Claude Code

### TL7. MCP setup guides built on sessions
- **Replaced by:** TL4. Guides that rely on the initialize handshake or the Mcp-Session-Id header describe the earlier specification.
- **Source:** S21 (2026-07-28)

## Gaps

- We have not checked which coding tools fully support the July MCP specification.
