# Code indexing: helping agents find their way

Written 2026-12-26 from the sources in [sources.md](../sources.md). Changed 2026-12-31 after our own tests on real Java and TypeScript code, and checked again 2027-01-01. Links to the code index lead to the `pilot` branch.

## Summary

- For a small repository, ordinary text search is often enough (IX1).
- An index pays off for questions about relationships, such as what breaks if a type changes (IX1, IX2).
- Test any index on your own questions. Results vary by task and model (IX3).
- For Java that is built anyway, read the compiled classes and search the text. That needs no index, and finds what Graphify misses (IX12). jQAssistant suits refactors and occasional checks (IX7).
- For web and mobile code, use Graphify, and search the import lines too (IX13). How much it sees depends on the framework (IX14).
- Graphify does not read Spring XML, so "nothing affected" is not proof (IX5, IX7).
- With many repositories of code other than Java, combine small local indexes with one shared index. See the [proposed design](code-index-design.md).

## Main approaches

| Approach | Good for | Limits |
| --- | --- | --- |
| Text search | Exact names and simple lookups; nothing to maintain | Many steps on relationship questions |
| Language server, such as Eclipse JDT or Serena | Exact definitions, references and call hierarchies in one project | Needs a project that builds |
| Compiled classes, together with text search | Callers in Java, across repositories | Needs a build. Names built at run time stay invisible |
| Code graph, such as jQAssistant or Graphify | Impact across repositories, builds and configuration | Must be updated as code changes |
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
- **Sources:** S129 (version 0.9.133, 2026-12-23), S131 (2026-12-26), S222 (2026-12-30)
- **Evidence:** project documentation, licence file and our tests
- **What to do:** use 0.9.138 or newer. Before that, a crafted or shared graph file could make two commands print files from outside the project.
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

### IX12. In Java, the compiled classes know every caller
- **Claim:** Of 2,505 callers in 4,485 Java files of the JDK, Graphify found 91%, a text search 97%, and the two together 98%. The rest never name the class in their source, as in `a.getB().run()`. The compiled classes name it.
- **Source:** S131 (2026-12-31)
- **Evidence:** our own test with 300 classes. The compiled classes were the truth in it, so they find everything by definition. That we read them correctly was checked against the JDK's own `jdeps`.
- **Watch out for:** every repository must have been compiled, and is seen with the library versions of that time. A file that was changed since is only searched as text. A call through a subclass names only the subclass. XML files, and constants that the compiler copies, always need the text search.
- **Applies to:** Java 21 and Graphify 0.9.138
- **Recheck by:** 2027-06-30

### IX13. In TypeScript, Graphify is almost never wrong, but misses users
- **Claim:** For 2,535 exported names, Graphify found 77% of the files that use them, or 86% with a workspace file that lists the repositories. Under 1% of its answers were wrong. A text search for the name found 99%, but 64% of its answers were wrong. Graphify together with a search through import lines found 99%, with 18% wrong.
- **Source:** S131 (2026-12-31)
- **Evidence:** our own test on 1,308 files of 15 open source packages, checked against the TypeScript compiler
- **What to do:** take Graphify's links as certain, and look at each user that only an import line shows.
- **Applies to:** Graphify 0.9.138
- **Recheck by:** 2027-01-31

### IX14. How much Graphify sees of a web or mobile app depends on the framework
- **Claim:** In small apps, inside one repository, it found all links between code files for React, Angular and Kotlin, 7 of 8 for Vue, 5 of 8 for Swift and none of 11 for Flutter. It never read Angular's HTML templates, or found React Native files for one platform. From another repository, none of the Angular users was found.
- **Source:** S131 (2026-12-31)
- **Evidence:** our own test with one small made-up app for each framework
- **What to do:** if you choose a framework for a new app and agents will write most of it, try the index on a small app first.
- **Applies to:** Graphify 0.9.138
- **Recheck by:** 2027-01-31

## Graphify and jQAssistant compared on Java

| | Graphify | jQAssistant |
| --- | --- | --- |
| Best for | Everyday questions: callers, implementations, affected code across repositories | Refactors, architecture rules, dead code questions and occasional checks |
| Reads | Source code, including uncommitted work | Compiled code, Maven and XML |
| Needs a build | No | Yes, for every repository in scope |
| Links inside a module found | 86% of class links, 70% of method calls | 96% of class links, 91% of method calls |
| Spring XML | Not read | Read |
| Rules that can fail a build | None found | Yes |
| Custom questions | Fixed commands and text search | Any graph query |
| Licence | Apache 2.0 | GPL 3.0, so ask whether your company allows it |

Source: S131 (2026-12-26)

**Our recommendation since 2026-12-31:**

- **Java:** compiled classes and a text search for everyday questions (IX12), as the [code index](https://github.com/Fungine/mycelium/blob/6a9ebd087c9c9db001029e480872c1cebe520914/features/code-index/README.md) does. jQAssistant before refactors and for occasional checks.
- **Web and mobile code:** Graphify for everyday questions (IX13, IX14). Build the index from one parent folder with `graphify extract . --code-only`, with a `pnpm-workspace.yaml` there that lists the repositories (IX13), and don't merge separate graphs. Search import lines and templates too.

This replaces our advice of 2026-12-26 to use Graphify for Java as well. That advice came before the test against the compiled classes. All results are in the [measurements](https://github.com/Fungine/mycelium/blob/6a9ebd087c9c9db001029e480872c1cebe520914/features/code-index/docs/measurements.md).

## How this fits mycelium

The [code index](https://github.com/Fungine/mycelium/blob/6a9ebd087c9c9db001029e480872c1cebe520914/features/code-index/README.md) answers who uses a Java class, from the compiled classes and a text search. Web and mobile code comes later, with Graphify.

The first version, built on jQAssistant, has been removed on the `pilot` branch. It also linked Angular calls to Java endpoints. Graphify did not do so in the test. A language server would complement either way for exact work inside one repository.

## Gaps

- No independent comparison on a large Java codebase was found. S130 includes Guava, but a competing vendor ran it.
- Nothing was tested on Bazzite, inside Droid or on company code, and jQAssistant not on Windows.
- Graphify was not tested on a real Angular application.
- Whether agents do better work with any of these is unknown.
