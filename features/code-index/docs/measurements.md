# Graphify and jQAssistant: which role for each

Researched 2026-12-26 with Graphify 0.9.133 and jQAssistant 2.9.1. No existing code was changed.

The first code index and the Graphify design that this page calls current or earlier were proofs of concept. They have been removed.

## Conclusion

**Since 2026-12-31, Java needs no index.** A later test on real code showed that the compiled classes, together with a text search, find every caller that names the class in its source or in its compiled code, and Graphify 91% of them. See [impact.py on real code](#impactpy-on-real-code). Graphify stays the choice for [web and mobile code](#graphify-on-web-and-mobile-code). What follows is the comparison of 2026-12-26.

The proposed split holds up: **Graphify as the everyday code index, jQAssistant for refactors and occasional checks.** It depends on three conditions:

1. **Index all repositories from one parent folder.** Do not build one graph per repository and join them with `merge-graphs`. That loses most links between repositories.
2. **Cover Spring XML another way.** Graphify does not read it, and reports "No affected nodes found" for a class that only XML uses. Agents must also search the XML files, or use jQAssistant before a refactor.
3. **At 40 or more repositories, use two levels.** Each repository gets its own small index that is refreshed often. One shared index is rebuilt on a schedule and served over MCP. See [Scale](#scale-40-or-more-repositories).

## What was measured

Both tools indexed the same 12 Spring Framework 6.2.11 modules (about 4,200 Java files). Each module stood in for a repository. The answers were compared with the compiled classes, read with the JDK's own `jdeps` and `javap`.

"Found" is the share of real links the tool reported. "Correct" is the share of reported links that the compiled classes confirm.

| Links between modules | Graphify, merged graphs | Graphify, one parent folder | jQAssistant |
|---|---|---|---|
| Class uses class: found | 31% | 95% | 95% |
| Class uses class: correct | 99% | 92% | 99.9% |
| Extends or implements: found | 0% | 96% | 100% |
| Method calls: found | 53% | 87% | 91% |
| Method calls: correct | 99% | 99.98% | 99% |

| Links inside a module | Graphify, one parent folder | jQAssistant |
|---|---|---|
| Class uses class: found | 86% | 96% |
| Extends or implements: found | 96% | 100% |
| Method calls: found | 70% | 91% |

Some of Graphify's unconfirmed 8% may be real. Source code can use things that leave no trace in compiled classes, such as inlined constants. This was not investigated.

### Why merging loses links

`merge-graphs` joins repositories only through method calls and identically declared types. It does not join inheritance, injected fields or imports. On mycelium's own fixture repositories it created no links between repositories, and `affected TradingNotificationService` found nothing. From one parent folder, the same question found the controller and its test in the other repository.

Merging also matches calls by short class name. In a small test it linked a call on `com.thirdparty.Client` to an unrelated `y.b.Client`. Indexing from one parent folder did not.

One parent folder has its own false links, though. When a test calls a statically imported `get(...)`, and only one indexed class has a method called `get`, Graphify guesses that this is the target. In a five-repository sample it created 15 such links between unrelated projects. They are marked `INFERRED`, so agents should confirm those in the code.

## Scale: 40 or more repositories

Tested on 42 public Java repositories, six of them large: Hibernate ORM, Spring Framework, Spring Boot, Kafka, Spring Security and Spring Integration. The machine had 4 processors and 15 GB of memory. Some runs overlapped, so times are approximate. Grouping (`--no-cluster` turns it off) was off unless stated.

| | Main code only | Main and test code |
|---|---|---|
| Java files | 39,000 | 73,000 |
| Java lines | 5.1 million | 10.4 million |
| Index from nothing | 9 min, 3.6 GB memory | 30 min, 8.4 GB memory |
| Index with grouping | 15 min | Not run |
| Graph file | 1.3 GB | 3.0 GB |
| MCP server start | 1 min | 2 min |
| "What is affected" over MCP | Under 0.3 s | About 1 s |
| Free-text question over MCP | 7 to 20 s | 11 to 43 s |
| MCP server memory | 3.5 GB | 9.3 GB |
| Same questions on the command line | 20 to 70 s each | Not run |

Indexing works at this size, but keeping one shared index current after every change does not:

- **`graphify update` after one small change** took over 4 minutes and 13 GB on the 39,000 files. A second attempt ran out of memory.
- **Indexing again with `extract`** took 7 minutes and 6 GB, so it is the safer way to refresh the shared index.
- **One large repository on its own** (3,500 to 4,500 Java files) took about 1 minute to index, 17 to 39 seconds to update and 6 to 9 seconds per command-line question.

Graphify refuses to update or serve over MCP a graph file above 512 MB until `GRAPHIFY_MAX_GRAPH_BYTES` is raised, for example to `16GB`. Both sizes above are over that limit.

Common class names become ambiguous. `JdbcTemplate` matched 4 places in main code and 15 with tests. Graphify lists the candidates instead of guessing, so agents must then name the file.

### Recommended setup at this scale

- **Per repository:** a small index, updated while the agent works. It answers most questions and includes uncommitted code.
- **Shared:** one index of all repositories, rebuilt nightly on one machine with `extract --code-only --no-cluster` and served over MCP to everyone. It answers questions that cross repositories. Leaving tests out makes it about half the size, but it then can't say which tests in other repositories are affected.
- The shared index is up to a day old. Agents should confirm its answers in the code.

## Strengths and weaknesses

| | Graphify | jQAssistant |
|---|---|---|
| Reads | Source, so uncommitted work and code that does not compile are included | Compiled classes, Maven files and XML |
| Setup | One Python package, no database | Java, plus a successful build of every repository |
| Time for the 12 modules | 53 s | 52 s to scan and 21 s to link, after building |
| After changing one file | 0.5 s on the small fixtures, 45 s on the 12 modules (15 s with `--no-cluster`) | Rebuild and rescan |
| Class used through its interface | Follows it by default | Data is there, but the current mycelium query does not follow it |
| Spring XML | Not read | Read. Beans and package scans need short queries, which mycelium already has |
| Rules that can fail a build | None found. It can list import cycles | Yes, with severities, reports and a baseline for existing violations |
| Custom questions | Fixed commands and free-text search | Any Cypher query |
| Misspelled or unknown class | Says no match, exit code 4 | Depends on the query |
| Claude Code | Installer adds instructions and hooks, and a local MCP server is available | Through mycelium's Neo4j setup |
| Droid | Installer adds instructions to `AGENTS.md` only, with no hook | Same as above |
| Licence | Apache 2.0 | GPL 3.0 |

### Spring XML example

Spring Petclinic's XML version defines `CallMonitoringAspect` only in `tools-config.xml`. Graphify found nothing affected by changing it. jQAssistant listed the bean, along with 15 others and all five package scans.

## Recommended roles

**Graphify, every day:** finding code, callers, implementations and affected code across repositories.

- Follow the two-level setup above. Build the shared index from one parent folder.
- Tell agents that "nothing affected" is not proof, and to search the XML files as well.
- Leave the hosted service out. The local tool is enough for this use.
- Decide whether to keep query logging. By default it saves each question to `~/.cache/graphify-queries.log`. `GRAPHIFY_QUERY_LOG_DISABLE=1` turns it off.

**jQAssistant, before refactors and for occasional checks:** complete impact including XML, architecture and design rules, and dead code questions.

- It can run by itself with its built-in database. The shared Neo4j server, its sanitizing step and the swap scripts are needed only if a shared index stays.
- It still needs your company's approval of its GPL licence, and a build of every repository in scope.

## Proposed design

Status: **proposed on 2026-12-26, nothing implemented.** The user chose the two levels, the local build on demand and the GitHub Action. How agents reach the shared index is still open. Results from the user's own code are still to come and may change the sizes below.

| | Local index | Shared index |
|---|---|---|
| Covers | One repository, including uncommitted code | All repositories, main branches only |
| Built by | The developer or the agent, on demand | A nightly GitHub Action |
| Stored as | `graphify-out/` in the repository, kept out of Git | One compressed file, published by the Action |
| Used for | Everyday work in that repository | Questions that cross repositories |
| Database | None. The agent queries the file | Depends on the open choice below |

### Local index

- The agent refreshes the index before relying on it, and after a pull or branch switch. An old index gives wrong answers.
- Graphify can also install Git hooks that rebuild after commits, merges and branch switches. These change the developer's repository setup, so they should be optional.
- Podman is not needed.

### Shared index

1. The Action checks out all repositories side by side in one folder. The workflow's default token reads only its own repository, so it needs a separate read-only token.
2. It runs `graphify extract . --code-only --no-cluster`.
3. It checks the result before publishing: every repository is present, and the graph has not shrunk sharply. If a check fails, the previous index stays in use.
4. It publishes the compressed graph with the commit of each repository, so that agents can see how old it is.

**Runner size:** GitHub's standard Linux runner for private repositories has 2 processors, 8 GB of memory and 14 GB of disk. In the 42-repository test, main code needed 3.6 GB of memory, so it should fit. Main and test code needed 8.4 GB, which does not. That would need a larger runner or a self-hosted one.

**File size:** compressed, the test graphs were 74 MB for main code and 146 MB with tests.

### Open: how agents reach the shared index

| | A. One MCP server | B. Shared Neo4j database | C. Each developer downloads the file |
|---|---|---|---|
| Runs on | One machine, always on | One machine, always on | Every developer's machine |
| Memory | 3.5 GB, or 9.3 GB with tests | Not measured | The same as A, for each developer |
| Agents ask through | Graphify's ready-made tools | Cypher queries that we write, plus a Neo4j MCP server | Graphify's ready-made tools |
| Custom queries and browsing | No | Yes | No |
| Work to build | Small | Large | Smallest |
| Main risk | Many users at once is untested | Graphify's export is unsuitable at this size | Uses a lot of memory on laptops |

**Recommendation: A.** It keeps Graphify's tools and needs no loading step. The Action builds the file, and the server picks it up. C is a good start for a pilot, because it needs no server. B is worth its cost only if custom graph queries are a real need.

For A:
- Graphify's server can run over HTTP with a shared key. Without one it accepts anyone who can reach it, so set a key and keep it on the internal network.
- The size limit on graph files must be raised, as described under [Scale](#scale-40-or-more-repositories).

For B, from reading Graphify's Neo4j export (not run):
- It sends one statement for each node and each link. The main-code graph has about 470,000 nodes and 1.9 million links.
- It looks up both ends of each link without using the indexes it creates, so loading should become very slow.
- It only adds and updates. Deleted code stays until the database is emptied.
- A usable version would need our own bulk import and a safe swap, much like the current code index.

## Effect on a new version

- The shared index becomes simpler: no compiling, database or publishing step. It still needs a nightly job and one machine with enough memory.
- The earlier Graphify design loads per-repository graphs into Neo4j. That should be dropped in favour of one parent folder.
- The two tools stay independent, so either can be replaced.

## Not tested

- Windows, Bazzite and Droid itself. Both tools ship Windows launchers or support Windows according to their documentation.
- Real company code. A script that measures it locally and reports only numbers was prepared for this. Spring's modules follow consistent conventions, so results on older code may be lower.
- Several people using one shared MCP server at the same time.
- Whether agents do better work with either tool. No independent evidence was found.
- Angular calls to Java endpoints. Graphify did not link the fixture's Angular service to its controller. mycelium's current index does.
- Two repositories that declare the same fully qualified class.

## Sources

- [Graphify package 0.9.133](https://pypi.org/project/graphifyy/): documentation, licence and source code
- [GitHub's runner sizes](https://docs.github.com/en/actions/reference/runners/github-hosted-runners), read 2026-12-26
- [jQAssistant manual](https://jqassistant.github.io/jqassistant/current): rules, severities, baseline and licence
- [Wavect's Graphify review](https://wavect.io/blog/graphify-review-codebase-knowledge-graph/), 2026-12-04: a consultancy's test on one Python repository
- Test code: Spring Framework 6.2.11 from Maven Central, and [Spring Petclinic, XML version](https://github.com/spring-petclinic/spring-framework-petclinic)

## impact.py on real code

Measured 2026-12-30 and 2026-12-31 on a Windows 11 PC with 16 processors, with Graphify 0.9.138.

The code was the sources of two modules of JDK 21.0.8, `java.desktop` and `java.xml`: 4,485 Java files, 59 MB, each module as one repository. For 300 classes picked at random, the files that each way names as users of the class itself (the first step) were compared with the compiled classes of the same JDK. A class counts as a caller if its compiled code calls a method of the class, reads a field, creates, casts, catches or extends it. That gave 2,505 real callers.

| | Callers found | Classes with every caller found |
|---|---|---|
| Graphify's links alone | 90.8 % | 60 % |
| Text search alone | 96.9 % | 88 % |
| Graphify and text search together | 98.3 % | 92 % |
| Compiled classes and text search, as `impact.py` does | 100 % | 100 % |

The last row is so by definition: the compiled classes are the truth in this comparison. That they were read correctly was checked against `jdeps -v`, which knows no link between two files that is missing.

Why there is no index for Java: Graphify 0.9.138 needed 149 seconds for these files, and 151 seconds again after one changed file, because it reads all dependent files again. The compiled classes need nothing before a question. The price: each repository must have been compiled once, and files that were changed since are only searched as text. Without any compiled class, the row "Text search alone" holds.

A question takes 5 seconds for `java.awt.Color` and 4 seconds for `javax.sound.midi.Patch`, the median of three runs, measured 2026-12-31. Both modules have no tests.

As a trial for a shared list, the names that the classes of these files use were written into one SQLite file: 4,386 files, 55,628 links, 1.7 MB, or 0.4 MB packed. One question to it takes about a millisecond.

## Graphify on web and mobile code

Measured 2026-12-31 on the same PC, with Graphify 0.9.138.

### Real TypeScript code

The code was 1,308 files of 15 open source packages, among them React Native libraries. Each package stood in for a repository. The TypeScript compiler gave the truth: 2,535 exported names with 6,152 uses in other files.

| | Users found | Wrong ones in the answers | Names with every user found |
|---|---|---|---|
| Text search for the name | 99.3 % | 64 % | 99 % |
| Graphify | 76.7 % | under 1 % | 74 % |
| Graphify, with a workspace file | 85.5 % | under 1 % | 81 % |
| Search through import lines | 98.0 % | 18 % | 97 % |
| Graphify with a workspace file, and import lines | 98.9 % | 18 % | 98 % |

- Text search is mostly wrong here, because many files declare the same names. Graphify is almost never wrong, but it misses users.
- The workspace file is a `pnpm-workspace.yaml` in the parent folder that lists the packages. Without it, Graphify found none of the 874 links between files of different packages. With it, it found 62 %. Inside a package it found 93 %.
- Each build of the index took about 20 seconds, also after one changed file.

### Small apps, one for each framework

These apps were written for the test, and the users of each class or component were noted by hand.

| | Users | Found by Graphify |
|---|---|---|
| Angular: TypeScript files of one repository | 32 | 32 |
| Angular: from another repository, by package name | 6 | 0 |
| Angular: HTML templates | 9 | 0 |
| React | 10 | 10 |
| React Native: files for one platform, such as `Button.ios.tsx` | 2 | 0 |
| Vue | 8 | 7 |
| Kotlin, with Compose | 9 | 9 |
| Swift, with SwiftUI | 8 | 5, and 1 wrong |
| Flutter | 11 | 0. It reads the imports, but doesn't connect them to files |

A real Angular application was not tested.
