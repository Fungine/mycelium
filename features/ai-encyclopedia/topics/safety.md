# Safety: permissions, sandboxing and prompt injection

Written 2026-12-26 from the sources in [sources.md](../sources.md).

## Summary

- Prompt injection has no reliable fix, so limit what a misled agent can do (SF1, SF2).
- Automatic approval is convenient but misses some harmful actions (SF3).
- Treat MCP servers and skills as untrusted software (SF4, SF5).

## Current claims

### SF1. Assume prompt injection can succeed
- **Claim:** A review of 78 studies found attack success above 85% when attackers adapt. Most of the 18 defences examined blocked less than half of such attacks.
- **Source:** S28 (2026-01-24)
- **Evidence:** review of published studies; newer defences are not covered
- **Recheck by:** 2027-01-26

### SF2. Limit access first
- **Claim:** Restrict file writes to the project and keep network access off unless it is needed. Codex runs this way by default. Give each tool narrow, short-lived credentials.
- **Sources:** S30 (undated), S23 (undated)
- **Evidence:** vendor documentation and OWASP guidance
- **Recheck by:** 2027-01-26

### SF3. Automatic approval does not replace review for high-stakes work
- **Claim:** Users approved 93% of permission prompts, so prompts alone protect little. Anthropic's automatic check wrongly blocked 0.4% of normal actions but missed 17% of real overreaching ones.
- **Source:** S29 (2026-03-25)
- **Evidence:** measured by the vendor. The 17% comes from only 52 cases. That prompts protect little is our inference.
- **Applies to:** Claude Code at launch of the feature. Codex also made automatic review the default for eligible sessions in December 2026 (S19).
- **Recheck by:** 2027-01-26

### SF4. Vet MCP servers, and check them again when they change
- **Claim:** Risks include instructions hidden in tool descriptions and servers that change their tools after approval. Pin and review definitions, sandbox local servers and confirm destructive actions. The July 2026 specification also moves more state handling to developers.
- **Sources:** S23 (undated), S22 (2026-06-25)
- **Evidence:** security guidance. S22 was written before the final specification.
- **Recheck by:** 2027-01-26

### SF5. Read a skill before installing it
- **Claim:** Among 98,380 public skills, 157 were confirmed malicious. Most of their vulnerabilities (84.2%) were in the plain-language instructions, not in code.
- **Source:** S24 (February 2026, revised 2026-03-14)
- **Evidence:** measured study of two registries in January 2026. The authors' method suggests 157 is a minimum.
- **Recheck by:** 2027-03-26

## Gaps

- Agent-written security flaws in ordinary code are only touched on, under EV4.
