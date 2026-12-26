# Code indexing: helping agents find their way

Written 2026-12-26 from the sources in [sources.md](../sources.md). The examples are for Java.

## Summary

- For a small repository, ordinary text search is often enough (IX1).
- An index pays off for questions about relationships, such as what breaks if a type changes (IX1, IX2).
- Test any index on your own questions. Results vary by task and model (IX3).
- For mycelium: Graphify suits everyday questions across repositories, and jQAssistant suits refactors and occasional checks (IX7).
- Graphify does not read Spring XML, so "nothing affected" is not proof (IX5, IX7).
- With many repositories, combine small local indexes with one shared index. See the [proposed design](code-index-design.md).

## Main approaches

| Approach | Good for | Limits |
| --- | --- | --- |
| Text search | Exact names and simple lookups; nothing to maintain | Many steps on relationship questions |
| Language server, such as Eclipse JDT or Serena | Exact definitions, references and call hierarchies in one project | Needs a project that builds |
| Code graph, such as mycelium's jQAssistant index or Graphify | Impact across repositories, builds and configuration | Must be updated as code changes |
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
- **Claim:** Graphify parses code locally into a graph and marks each link as read from the source or inferred. It is Apache 2.0, runs on Windows and Linux, and installs into both Claude Code and Droid. In Droid it adds instructions only, with no hook. Documents and images do need a model, so use its `--code-only` option for code alone.
- **Sources:** S129 (version 0.9.133, 2026-12-23), S131 (2026-12-26)
- **Evidence:** project documentation, licence file and our tests
- **Watch out for:** its optional hosted service is separate from the local tool. The installer changes the agent's settings and hooks.
- **Recheck by:** 2027-01-26

### IX5. Graphify follows Java interfaces, but not Spring XML
- **Claim:** In our small trial, it linked a service to the interface it uses and to that interface's implementation. It also linked an event class to the code that sends it and the code that listens. It skipped the Spring XML file, so links defined only there were missing.
- **Source:** S129 (version 0.9.133, 2026-12-23)
- **Evidence:** our own run on Linux on 2026-12-26, with six small Java files and one XML file. IX7 has the larger test.
- **Recheck by:** 2027-01-26

### IX6. Code graphs miss links and have not been shown to help agents find files
- **Claim:** A competitor's benchmark scored Graphify 55.9 out of 100 on the Java library Guava, against 79.0 for the competitor's own tool. After seven code changes, Graphify's updated graph missed up to 29 links. In the same benchmark, agents found the right files about 90% of the time with or without graph tools.
- **Source:** S130 (2026-10-22)
- **Evidence:** measured, but run by the maker of a competing tool on repositories it chose
- **What to do:** rebuild the graph fully at times, and confirm important answers in the code.
- **Recheck by:** 2027-03-26

### IX7. Graphify finds most links across repositories if they are indexed together
- **Claim:** From one parent folder, Graphify found 95% of class links and 87% of method calls between modules. jQAssistant found 95% and 91%. Building one graph for each repository and merging them cut Graphify to 31% and 53%.
- **Source:** S131 (2026-12-26)
- **Evidence:** our own test on 12 Spring Framework modules, about 4,200 Java files, checked against the compiled classes. Each module stood in for a repository.
- **Applies to:** Graphify 0.9.133 and jQAssistant 2.9.1. Older company code may give lower results.
- **Recheck by:** 2027-01-26

## Graphify and jQAssistant: a role for each

| | Graphify | jQAssistant |
| --- | --- | --- |
| Best for | Everyday questions: callers, implementations, affected code across repositories | Refactors, architecture rules, dead code questions and occasional checks |
| Reads | Source code, including uncommitted work | Compiled code, Maven and XML |
| Needs a build | No | Yes, for every repository in scope |
| Links inside a module found | 86% of class links, 70% of method calls | 96% of class links, 91% of method calls |
| Spring XML | Not read | Read |
| Rules that can fail a build | None found | Yes |
| Custom questions | Fixed commands and text search | Any graph query |
| Licence | Apache 2.0 | GPL 3.0, with approval still open in mycelium |

Source: S131 (2026-12-26)

**Our recommendation:** use Graphify as the everyday index for agents, and jQAssistant before refactors and for occasional checks. Two conditions apply:

1. **Build the shared index from one parent folder** with `graphify extract . --code-only`. Do not merge separate graphs.
2. **Cover Spring XML another way.** Tell agents to search the XML files too, or use jQAssistant before a refactor.

This replaces our earlier advice from the same day to keep jQAssistant as the main index. That advice came before the test on real Spring code. The full results are in the [comparison](https://github.com/Fungine/mycelium/blob/d8b5b614868e91ddaae30fb6c3616ce2d2aebd95/features/graphify-index/docs/comparison-2026-12-26.md).

With many repositories, use a small local index for each one and a shared one rebuilt nightly. See the [code index design](code-index-design.md).

## How this fits mycelium

As of 2026-12-26, the working [code index](../../code-index/README.md) still uses jQAssistant, and the [Graphify index](../../graphify-index/README.md) is only a design. That design loads one graph for each repository into Neo4j, which the comparison advises dropping in favour of one parent folder.

The existing index also links Angular calls to Java endpoints. Graphify did not do so in the test. A language server would complement either tool for exact work inside one repository.

## Gaps

- No independent comparison on a large Java codebase was found. S130 includes Guava, but a competing vendor ran it.
- Neither tool was tested on Windows, on Bazzite, inside Droid or on company code.
- Whether agents do better work with either tool is unknown.
