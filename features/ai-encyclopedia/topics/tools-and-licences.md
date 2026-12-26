# Tools and licences: free and open source first

Written 2026-12-26 from the sources in [sources.md](../sources.md). Licences were read from each project's repository on that day. This is a summary, not legal advice.

## Rule for this knowledge base

This rule covers the tools around the agent. The chosen agents, Claude Code and Factory's Droid, are commercial products.

Recommend free and open source tools first. Show the licence of every recommended tool. Keep paid or source-available options only when they add something, and mark them.

## Summary

- Every check in the [design loop](design-checks.md) can be built from free, open source tools (OS1).
- Some free tools use the GPL, which your company may need to approve (OS2).
- "Free to use" is not always open source. OpenRewrite's Spring recipes are the main case here (OS3).
- Open source coding agents exist. The model behind them is a separate choice and a separate cost (OS4).

## Recommended tools

| Purpose | Tool | Licence |
| --- | --- | --- |
| Architecture rules | [ArchUnit](https://github.com/TNG/ArchUnit) | Apache 2.0 |
| Spring module boundaries | [Spring Modulith](https://github.com/spring-projects/spring-modulith) | Apache 2.0 |
| Domain-driven design roles | [jMolecules](https://github.com/xmolecules/jmolecules) and its [integrations](https://github.com/xmolecules/jmolecules-integrations) | Apache 2.0 |
| Written domain model | [Context Mapper](https://github.com/ContextMapper/context-mapper-dsl) and its [ArchUnit extension](https://github.com/ContextMapper/context-mapper-archunit-extension) | Apache 2.0 |
| Domain model over MCP | [Context Mapper MCP server](https://github.com/thijs-hakkenberg/contextmapper_mcp) | MIT |
| Everyday code graph across repositories | [Graphify](https://github.com/Graphify-Labs/graphify) | Apache 2.0; older parts MIT |
| Code graph for refactors and architecture checks | [jQAssistant](https://github.com/jQAssistant/jqassistant) with [Neo4j Community](https://github.com/neo4j/neo4j) | GPL 3.0 |
| Code graph over MCP | [mcp-neo4j-cypher](https://github.com/neo4j-contrib/mcp-neo4j) | MIT |
| Code navigation for Java | [Eclipse JDT Language Server](https://github.com/eclipse-jdtls/eclipse.jdt.ls) | EPL 2.0 |
| Code navigation over MCP | [Serena](https://github.com/oraios/serena) | GPL 3.0 or later; its language server library is MIT |
| Formatting | [Spotless](https://github.com/diffplug/spotless) | Apache 2.0 |
| Eclipse formatter inside IntelliJ | [Adapter for Eclipse Code Formatter](https://github.com/krasa/EclipseCodeFormatter) | Apache 2.0 |
| Test strength (mutation testing) | [PIT](https://github.com/hcoles/pitest) | Apache 2.0 |
| Bugs and security in Java | [SpotBugs](https://github.com/spotbugs/spotbugs) with [Find Security Bugs](https://github.com/find-sec-bugs/find-sec-bugs) | LGPL |
| Security patterns | [Opengrep](https://github.com/opengrep/opengrep) | LGPL 2.1 |
| Leaked secrets | [Gitleaks](https://github.com/gitleaks/gitleaks) | MIT |
| Skill packs | Superpowers, Ponytail, Spec Kit, OpenSpec, BMAD Method, Compound Engineering, gstack | MIT |

PIT, SpotBugs, Find Security Bugs, Opengrep and Gitleaks are proposals to try. We have checked their licences but have not evaluated them.

## Not fully open source

| Tool | Terms | Free alternative |
| --- | --- | --- |
| SonarQube architecture for agents | Paid Cloud plan, and its MCP server is source-available | ArchUnit, Spring Modulith |
| OpenRewrite's Spring and Java upgrade recipes | Source-available, free for internal use | Apache-licensed OpenRewrite core with your own recipes |
| OpenRewrite recipes for newer Spring Boot versions | Moderne customers only | Your own recipes, or an agent with tests |
| Semgrep's published rules | Separate rules licence; the engine is LGPL 2.1 | Opengrep with rules you wrote or whose licence you checked |
| IntelliJ IDEA | Core is free to use, and open source builds are separate (S102) | The build tools above work without any IDE |
| Claude Code and Droid | Commercial products; Droid's licence text was not checked | None needed, as these are the chosen agents. OS4 lists open source ones. |

## Current claims

### OS1. The design loop needs no paid checking tool
- **Claim:** Tests, architecture rules, domain-driven design roles and formatting are all covered by Apache-licensed tools. The reviewer step still needs a coding agent and a model.
- **Source:** S99 (2026-12-26)
- **Evidence:** licence files
- **Recheck by:** 2027-06-26

### OS2. Ask about the GPL early
- **Claim:** jQAssistant, its plugins, Neo4j Community and Serena use the GPL. Its main duties apply when software is passed on to others, so internal use is usually simpler. Your company may still require approval. mycelium's own notes list this approval as open.
- **Source:** S99 (2026-12-26)
- **Evidence:** licence files, and the [code index approvals](../../code-index/docs/approvals.md). The reading of the GPL is general knowledge, not legal advice.
- **Recheck by:** 2027-06-26

### OS3. Check OpenRewrite recipe by recipe
- **Claim:** The core is Apache 2.0. The Spring and Java migration recipes are source-available, which allows internal use but not offering them to others. Upgrades to newer Spring Boot versions are for paying customers.
- **Sources:** S100 (undated), S99 (2026-12-26)
- **Evidence:** vendor licensing page and licence files
- **Recheck by:** 2027-01-26

### OS4. An open source agent does not make the model free
- **Claim:** OpenCode, OpenHands, Codex CLI, Gemini CLI, Qwen Code, Cline and goose are open source, under MIT or Apache 2.0. A hosted model is normally billed separately. An open-weight model avoids that bill but needs your own hardware.
- **Sources:** S99 (2026-12-26), S101 (2026-06-26)
- **Evidence:** licence files, and one practitioner's test that ran models of about 30 billion parameters in three coding tools on a Mac or a small workstation
- **Recheck by:** 2027-01-26

## Gaps

- Open-weight models have not been compared with hosted ones on Java work.
- Whether free IntelliJ includes its MCP server was not confirmed.
