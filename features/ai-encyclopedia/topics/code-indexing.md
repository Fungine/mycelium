# Code indexing: helping agents find their way

Written 2026-12-26 from the sources in [sources.md](../sources.md). The examples are for Java.

## Summary

- For a small repository, ordinary text search is often enough (IX1).
- An index pays off for questions about relationships, such as what breaks if a type changes (IX1, IX2).
- Test any index on your own questions. Results vary by task and model (IX3).

## Main approaches

| Approach | Good for | Limits |
| --- | --- | --- |
| Text search | Exact names and simple lookups; nothing to maintain | Many steps on relationship questions |
| Language server, such as Eclipse JDT or Serena | Exact definitions, references and call hierarchies in one project | Needs a project that builds |
| Code graph, such as mycelium's jQAssistant index | Impact across repositories, builds and configuration | Must be rebuilt as code changes |
| Semantic search | Finding code by meaning when names are unknown | Needs an index, and results are approximate |

This table is our summary. The claims below give the sources.

## Current claims

### IX1. Structure helps most on hard questions
- **Claim:** On simple lookups, text search was as accurate as three indexing tools but cost more. On hard questions, it finished 83% of runs and cost $0.42 per task, against $0.02 to $0.07 for the others.
- **Source:** S72 (June 2026)
- **Evidence:** 936 runs by the author of one of the tools. There were only 6 hard questions, and the accuracy difference was not significant.
- **Applies to:** one Python repository, using Claude models
- **Recheck by:** 2027-03-26

### IX2. Language servers give the agent exact answers
- **Claim:** Claude Code has a Java plugin based on Eclipse's language server, with type search, call hierarchy and import organising. IntelliJ's MCP server offers symbol search, call analysis, inspections and safe renaming.
- **Sources:** S73 (undated), S71 (undated)
- **Evidence:** vendor documentation
- **Recheck by:** 2027-01-26

### IX3. No retrieval method wins everywhere
- **Claim:** JioHotstar compared file search with five retrieval tools. One tool beat file search on harder tasks, while retrieval added overhead on simpler ones.
- **Source:** S74 (2026-11-11)
- **Evidence:** news report of a company's tests; it gives no figures
- **Recheck by:** 2027-03-26

## How this fits mycelium

The [code index](../../code-index/README.md) is a code graph. It covers what a language server in one project cannot: impact, tests and applications across repositories, Spring XML and Angular calls. A language server would complement it for work inside one repository, where the graph can be out of date between nightly builds.

## Gaps

- No independent comparison on a large Java codebase was found.
