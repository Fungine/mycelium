# Features (Phase 0 + F1 pilot)

What the code index does today. Each feature lists the question it answers, how to ask it, what it adds to the graph, its known limits, and the test that pins it.
Design and decisions: [architecture.md](architecture.md).

All queries run against the read-only reader: `scripts/query.sh <name> key=value …`, or through MCP ([mcp.md](mcp.md)). Every query file starts with a `// name: / params: / returns:` header. An unknown FQN returns a single `not-in-index` row instead of an empty result, so "no impact" and "not indexed" can't be confused.

## 1. Multi-repo scan into one shared graph
- **What:** every repo in `index-repos.yml` is built (`build.sh`) and scanned by jQAssistant 2.9.1 into one Neo4j graph (`load.sh`): bytecode from `classes/` and `test-classes/`, Maven poms (all modules of multi-module repos), and XML/properties resources (via `classes/`). `java-classpath:Resolve` then links types across repos.
- **Graph:** jQA's Java, Maven and XML model. Every artifact and file node is tagged `repo`, `commit`, `state`, `stale`. Types in test-classes get the `:Test` label.
- **Limits:** HEAD only (the release slice is a later phase).
- **Tests:** `load.bats`, `build.bats`, `fixtures.bats`.

## 2. Impact of changing a type: `impact-of-type fqn=…`
- **Answers:** which types in *other* artifacts depend on or invoke this type, and in which repo or module. Inner classes work too (`Outer$Inner`).
- **Tests:** `impact.bats`, `incident.bats`.

## 3. Tests that may break: `tests-touching-type fqn=…`
- **Answers:** which tests, in any repo, use the type. This is the incident case: a util change broke an XML-context test in another repo.
- **Columns:** `repo, testClass, link, via, distance`.
  - `certain` links (`via` = `bytecode`, `xml-mock`) come first.
  - `may-load` links (`via` = `xml-context`, `scan`) carry `distance`, the number of XML import hops.
- **How the links are found:**
  - Bytecode references give `TESTS_OR_MOCKS`.
  - Mockito mock beans in test XML give `MOCKS`.
  - `@ContextConfiguration(locations|value|classes)` is followed, including when it is inherited from a base test class. The resolver then follows XML imports to bean definitions and component scans, which gives `CONTEXT_MAY_LOAD`.
- **Limits:** `@SpringJUnitConfig`, `@SpringBootTest(classes=)`, `@Import` and `@ImportResource` are not recognised yet.
- **Tests:** `incident.bats`.

## 4. Spring XML model
- **What:** Spring XML is modelled as a graph. Each Spring beans document becomes `:SpringXml {repo, path, test}`, with these edges:
  - `IMPORTS {location}`, resolved across repos by classpath suffix;
  - `IMPORTS_UNRESOLVED → :UnresolvedImport`;
  - `DEFINES → :SpringBean {id, name, class} -[:OF_TYPE]→ :Type`;
  - `SCANS {basePackage} → :Package`;
  - `SCANS_UNRESOLVED → :UnresolvedScan`.
- Placeholders such as `${env}` are kept as unresolved nodes, never dropped.
- **Limits:**
  - `component-scan` is matched only when it uses the prefixed context namespace.
  - `..` in relative imports is not normalised.
- **Tests:** `spring-xml.bats`.

## 5. Applications and consumers
- **`apps-containing-artifact artifactId=…`:** which deployable applications ship this artifact, through transitive Maven dependencies (up to 10 hops).
- **`consumers-of-artifact groupId=… artifactId=…`:** which repos or modules declare a dependency on it, and at what declared version. Test scope counts.
- **Graph:** `(:Application {name, packaging})-[:ASSEMBLES]→(:Artifact)`, from the team-maintained seed list `applications.yml`; plus the derived `(:Pom)-[:DEPENDS_ON_ARTIFACT {scope, declaredVersion}]→(:Pom)`.
- **Matching:** by `groupId:artifactId`, ignoring version. A `groupId` or version inherited from a parent pom is filled in.
- **Limits:**
  - parent inheritance is followed one level only;
  - `declaredVersion` for `${…}` and dependencyManagement versions is unverified.
- **Tests:** `apps.bats`.

## 6. REST endpoints and the Angular bridge: `callers-of-endpoint path=…`
- **Java side:** `(:Method)-[:SERVES]→(:Endpoint {method, path})` comes from `@RequestMapping` and `@Get/Post/Put/Delete/PatchMapping` (class plus method paths).
  - Paths are normalised: one leading slash, no trailing slash, path variables become `{*}`.
  - A mapping with no HTTP method gets `ANY`.
- **Angular side:** `extract-ts-endpoints.sh` greps `this.http.get|post|put|delete|patch(...)` calls in `src/**/*.service.ts`.
  - Leading `${base}` is dropped, and other `${…}` become `{*}`.
  - Scheme, host, query and fragment are stripped.
  - Calls the extractor can't read are counted as skipped.
  - The result is `(:TsFile {repo, path})-[:CALLS {line, method}]→(:Endpoint)`.
- **Answers:** `side` = `java`, `angular`, or `angular-unmatched` (a UI call with no backend endpoint).
- **Limits:**
  - Feign/client interfaces count as servers.
  - Multi-line and variable URLs are skipped.
  - A literal `'{id}'` path is skipped.
- **Tests:** `apps.bats` (Java), `endpoints.bats`.

## 7. Index health: `index-health`
- **Answers:** for the latest run, each repo's state: `fresh` (built now), `stale` (build failed, last-good copy used), `missing` (no build at all), or `excluded` (restricted, poms only). Also its commit and build time.
- **Graph:** `(:IndexRun {id, startedAt, finishedAt, status: ok|partial})-[:SCANNED {state, commit, builtAt}]→(:Repo)`. A run is `partial` if any repo is `missing`.
- **Limits:** only the latest run is kept, because each nightly run rebuilds the graph from scratch.
- **Tests:** `health.bats`.

## 8. No values in the shared graph (sanitize and audit gate)
- **What `90-sanitize` removes:**
  - `.properties` values (keys are kept);
  - XML text and attribute values, except the Spring allowlist (`class, id, name, ref, resource, base-package, …`) and Mockito mock FQNs;
  - Java constant field values;
  - free text from pom.xml files: names, URLs, emails, SCM connections, descriptions.
- **The gate:** `sanitize-gate.sh` runs the generic `sanitize-audit`, which flags any node property name outside the structural allowlist. It runs before the dump, and the load fails closed on any row.
- **Limits:**
  - Annotation literal values are kept, because concepts need paths and locations from them.
  - On real repos, expect the gate to stop loads until a few more Maven and annotation value kinds are stripped.
- **Tests:** `sanitize.bats`.

## 9. Safe publish: offline dump and reader swap
- **What:** `load.sh` dumps the sanitized writer atomically (to a temp file, then renamed). `swap.sh` then loads the dump into the read-only reader.
- **Exit codes:**
  - `5`: no dump; the reader was never stopped.
  - `6`: the load failed; the reader is restored from its backup.
  - `7`: manual action needed.
  - `4`: a load holds the lock.
- **Read-only check:** after every swap, the script asserts the reader is read-only again.
- **Tests:** `swap.bats`, `env.bats`.

## 10. Agent access (MCP)
- **What:** agents query the reader through `mcp-neo4j-cypher` (MIT) in read-only mode, using only `READER_PASSWORD`. Setup and the checklist are in [mcp.md](mcp.md). Registering the server is left to you.
- **Tests:** `mcp.bats` (reader-side guarantees).

## 11. CI and team-VM rollout
- **What:**
  - `index-build.yml`: nightly or dispatched. A clone job holds the read token; a matrix build job holds no secrets.
  - `index-load.yml`: runs on the self-hosted `index-host` runner, and only from trusted default-branch runs.
  - `lint.yml`: actionlint, plus bats on a separate fixture runner.
  - Quadlet units for the team VM.
- **Status:** checked statically only. Gated on approvals A5, A6 and P7, and on the open SNAPSHOT/Nexus decision. See [rollout.md](rollout.md).

## Not built (by decision)
- **Graphify:** design-only README ([`features/graphify-index/`](../../graphify-index/README.md)).
- **TypeScript jQA plugin trial (Task 12) and real-repo pilot (Task 15):** parked. They need a real Angular app, real repos, and approvals A1 and A2.
- **Follow-ups:** [followups.md](followups.md).
