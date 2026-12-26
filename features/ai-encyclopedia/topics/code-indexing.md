# Code indexing: helping agents find their way

Written 2026-12-26 from the sources in [sources.md](../sources.md). The examples are for Java.

## Summary

- For a small repository, ordinary text search is often enough (IX1).
- An index pays off for questions about relationships, such as what breaks if a type changes (IX1, IX2).
- Test any index on your own questions. Results vary by task and model (IX3).
- Graphify is a quick, free way to get a Java code graph, but it does not read Spring XML (IX4, IX5).

## Main approaches

| Approach | Good for | Limits |
| --- | --- | --- |
| Text search | Exact names and simple lookups; nothing to maintain | Many steps on relationship questions |
| Language server, such as Eclipse JDT or Serena | Exact definitions, references and call hierarchies in one project | Needs a project that builds |
| Code graph, such as mycelium's jQAssistant index or Graphify | Impact across repositories, builds and configuration | Must be rebuilt as code changes |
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

### IX4. Graphify maps Java source without a build or a model
- **Claim:** Graphify parses code locally into a graph and marks each link as read from the source or inferred. It is Apache 2.0, runs on Windows and Linux, and installs into both Claude Code and Droid. Documents and images do need a model, so use its `--code-only` option for code alone.
- **Source:** S129 (version 0.9.133, 2026-12-23)
- **Evidence:** project documentation and licence file
- **Watch out for:** its optional hosted service is separate from the local tool. The installer changes the agent's settings and hooks.
- **Recheck by:** 2027-01-26

### IX5. Graphify follows Java interfaces, but not Spring XML
- **Claim:** In our small trial, it linked a service to the interface it uses and to that interface's implementation. It also linked an event class to the code that sends it and the code that listens. It skipped the Spring XML file, so links defined only there were missing.
- **Source:** S129 (version 0.9.133, 2026-12-23)
- **Evidence:** our own run on Linux on 2026-12-26, with six small Java files and one XML file. This shows what it can do, not how accurate it is on a large codebase.
- **Recheck by:** 2027-01-26

### IX6. Code graphs miss links and have not been shown to help agents find files
- **Claim:** A competitor's benchmark scored Graphify 55.9 out of 100 on the Java library Guava, against 79.0 for the competitor's own tool. After seven code changes, Graphify's updated graph missed up to 29 links. In the same benchmark, agents found the right files about 90% of the time with or without graph tools.
- **Source:** S130 (2026-10-22)
- **Evidence:** measured, but run by the maker of a competing tool on repositories it chose
- **What to do:** rebuild the graph fully at times, and confirm important answers in the code.
- **Recheck by:** 2027-03-26

## Graphify or jQAssistant

| | jQAssistant index | Graphify |
| --- | --- | --- |
| Reads | Compiled code, Maven and XML | Source code |
| Spring XML | Yes | No, in our trial |
| Needs a build | Yes | No |
| Certainty | Scans of compiled code | Marks which links are inferred |
| Licence | GPL 3.0 | Apache 2.0 |
| State in mycelium | Primary index | Design only, deferred on 2026-12-18 |

**Our recommendation:** keep jQAssistant as the main index, because Spring XML matters in a legacy Spring estate. Graphify is worth trying as a quick map of a single repository, or if the GPL approval is refused.

[mycelium's Graphify design](../../graphify-index/README.md) asks for a check of Java support and the Neo4j options before any work. Java works, as IX5 shows. The export command can push straight to Neo4j, but its options do not include one for a custom node label or a repository name, which the design expects. We read this in the code and did not run a push.

Sources: S129, and mycelium's [architecture notes](../../code-index/docs/architecture.md)

## How this fits mycelium

The [code index](../../code-index/README.md) is a code graph. It covers what a language server in one project cannot: impact, tests and applications across repositories, Spring XML and Angular calls. A language server would complement it for work inside one repository, where the graph can be out of date between nightly builds.

## Gaps

- No independent comparison on a large Java codebase was found. S130 includes Guava, but a competing vendor ran it.
- Graphify was not tried on Windows, on a large repository or against the jQAssistant index.
