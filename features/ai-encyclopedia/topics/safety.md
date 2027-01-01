# Safety: permissions, sandboxing and prompt injection

Written 2026-12-26, updated 2027-01-01, from the sources in [sources.md](../sources.md).

## Summary

- Prompt injection has no reliable fix, so limit what a misled agent can do (SF1, SF2).
- Automatic approval is convenient but misses some harmful actions (SF3).
- Treat MCP servers and skills as untrusted software (SF4, SF5).
- Start the agent only in project folders, and do not trust a file name in an approval prompt (SF8, SF9).
- Scan generated code for security problems, especially in Java (SF6).

For sandbox differences between Windows and Linux, see [Windows and Linux](windows-and-linux.md).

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

### SF6. Working code is often not secure code
- **Claim:** In one benchmark, about 10% of agent solutions were both working and secure, and security hints barely helped. In another test, 29% of generated Java passed the security check, the lowest of four languages.
- **Sources:** S93 (December 2025, revised 2026), S94 (2026-03-24)
- **Evidence:** one academic study on Python with older models, and one test by a vendor of scanning tools using 80 short tasks
- **What to do:** run a security scanner in the build, such as SpotBugs with Find Security Bugs (free, not yet evaluated here), and review login, input handling and logging by hand.
- **Recheck by:** 2027-01-26

### SF7. Check every new dependency
- **Claim:** Models invent package names, in at least 5.2% of samples from commercial models and 21.7% from open ones. Attackers can register such names. Newly published versions are a second risk: of ten attacks studied, eight were active for less than a week.
- **Sources:** S200 (revised 2025-03-02), S201 (2026-03-04), S202 (2026-07-14)
- **Evidence:** the first study covers Python and JavaScript with older models, not Maven. The second is a small review.
- **What to do:** let a person approve each new entry in pom.xml, and wait a few days before taking new versions. Dependabot waits three days by default. We found no such setting in Maven itself.
- **Recheck by:** 2027-03-26

### SF8. Start the agent only inside a project folder
- **Claim:** A planted AGENTS.md in the Downloads folder made Codex install an unknown package in over 90% of attempts. A planted CLAUDE.md made Claude Code send its traffic elsewhere about half the time.
- **Source:** S215 (2026-10-27)
- **Evidence:** a security vendor's test, reported by the Cloud Security Alliance. Reports differ on how often code ran in Claude Code.
- **What to do:** do not start an agent in Downloads, your home folder or a parent folder with unknown content. Require a review for changes to instruction and settings files. UR2 covers the same risk in pull requests.
- **Applies to:** Codex and Claude Code. Droid was not named, but it reads AGENTS.md too.
- **Recheck by:** 2027-01-31

### SF9. An approval prompt may not show the real target
- **Claim:** A link inside a project can make a harmless file name point to a sensitive file, such as an SSH key. Six coding tools were affected. Amazon, Google and Cursor fixed it. Anthropic said it is outside what Claude Code protects against.
- **Source:** S216 (July 2026)
- **Evidence:** security research by Wiz, read in a news report. We have not checked whether Claude Code changed since.
- **What to do:** open unknown repositories in a sandbox, container or virtual machine (PL3).
- **Recheck by:** 2027-01-31

## Gaps

- No recent security comparison of the newest models on Java projects was found.
