# Graphify and jQAssistant: which role for each

Researched 2026-12-26 with Graphify 0.9.133 and jQAssistant 2.9.1. No existing code was changed.

## Conclusion

The proposed split holds up: **Graphify as the everyday code index, jQAssistant for refactors and occasional checks.** It depends on two conditions:

1. **Index all repositories from one parent folder.** Do not build one graph per repository and join them with `merge-graphs`. That loses most links between repositories.
2. **Cover Spring XML another way.** Graphify does not read it, and reports "No affected nodes found" for a class that only XML uses. Agents must also search the XML files, or use jQAssistant before a refactor.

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

- Keep all repositories under one parent folder and index that folder with `graphify extract . --code-only`.
- Tell agents that "nothing affected" is not proof, and to search the XML files as well.
- Leave the hosted service out. The local tool is enough for this use.
- Decide whether to keep query logging. By default it saves each question to `~/.cache/graphify-queries.log`. `GRAPHIFY_QUERY_LOG_DISABLE=1` turns it off.

**jQAssistant, before refactors and for occasional checks:** complete impact including XML, architecture and design rules, and dead code questions.

- It can run by itself with its built-in database. The shared Neo4j server, its sanitizing step and the swap scripts are needed only if a shared index stays.
- It still needs the GPL approval (A1), and a build of every repository in scope.

## Effect on a new version

- The shared index becomes much smaller: no nightly build, database server or publishing step for everyday questions.
- The [earlier Graphify design](../README.md) loads per-repository graphs into Neo4j. That should be dropped in favour of one parent folder.
- The two tools stay independent, so either can be replaced.

## Not tested

- Windows, Bazzite and Droid itself. Both tools ship Windows launchers or support Windows according to their documentation.
- Real company code. Spring's modules follow consistent conventions, so results on older code may be lower.
- Whether agents do better work with either tool. No independent evidence was found.
- Angular calls to Java endpoints. Graphify did not link the fixture's Angular service to its controller. mycelium's current index does.
- Two repositories that declare the same fully qualified class.

## Sources

- [Graphify package 0.9.133](https://pypi.org/project/graphifyy/): documentation, licence and source code
- [jQAssistant manual](https://jqassistant.github.io/jqassistant/current): rules, severities, baseline and licence
- [Wavect's Graphify review](https://wavect.io/blog/graphify-review-codebase-knowledge-graph/), 2026-12-04: a consultancy's test on one Python repository
- [Review of the current code index](https://github.com/fungine/mycelium/blob/claude/project-thread-2fwvii/features/code-index/docs/review-2026-12-26.md)
- Test code: Spring Framework 6.2.11 from Maven Central, and [Spring Petclinic, XML version](https://github.com/spring-petclinic/spring-framework-petclinic)
