# Code index design: local and shared

Written 2026-12-26, updated 2027-01-01, from the sources in [sources.md](../sources.md).

**Status: replaced for Java on 2026-12-31.** The [code index](https://github.com/Fungine/mycelium/blob/6a9ebd087c9c9db001029e480872c1cebe520914/features/code-index/README.md) reads the compiled classes instead of an index ([IX12](code-indexing.md#ix12-in-java-the-compiled-classes-know-every-caller)). Nothing of the design below was built. It still holds for a large graph of other code, and its measurements stay.

**For Java, the shared part gets much smaller:** each main build writes down which classes its code uses, and a nightly job joins that into one file. For 4,386 Java files, a trial gave 1.7 MB, so 73,000 files would take about 30 MB. That fits on every PC and needs no server. This isn't built yet.

## Summary

- Each repository gets a small local index, built on demand and refreshed before use (IX8).
- One shared index of all repositories is rebuilt nightly by a GitHub Action (IX9).
- We recommend serving the shared index over MCP, not from a database (IX10).
- Both levels were planned with Graphify. jQAssistant stays for refactors and occasional checks (IX7).

## The two levels

| | Local index | Shared index |
| --- | --- | --- |
| Covers | One repository, including uncommitted code | All repositories, main branches only |
| Built by | The developer or the agent, on demand | A nightly GitHub Action |
| Stored as | `graphify-out/` in the repository, kept out of Git | One compressed file, published somewhere private |
| Used for | Everyday work in that repository | Questions that cross repositories |
| Age | Refreshed before use | Up to a day old |
| Database | None. The agent queries the file. | None with MCP |

Podman is not needed for the local index. It could run the MCP server for the shared one.

## Rules for agents

1. Use the local index for the repository you are changing.
2. Refresh it before relying on it, and after a pull or branch switch.
3. Use the shared index only for questions that cross repositories, and confirm its answers in the code.
4. "Nothing affected" is not proof. Search the Spring XML files too (IX5).
5. When a class name matches several places, name the file.
6. Confirm links marked `INFERRED` in the code.

Graphify can also rebuild the index through Git hooks. Keep that optional, because it changes the developer's repository setup.

## Building the shared index

1. The Action checks out all repositories side by side in one folder. It needs its own read-only token, because the default token reads only the workflow's repository.
2. It runs `graphify extract . --code-only --no-cluster`.
3. It checks that every repository is present and that the graph has not shrunk sharply. If a check fails, the previous index stays in use.
4. It publishes the compressed file with the commit of each repository, so agents can see how old it is.

## Open choice: how agents reach the shared index

| | A. One MCP server | B. Shared Neo4j database | C. Each developer downloads the file |
| --- | --- | --- | --- |
| Runs on | One machine, always on | One machine, always on | Every developer's machine |
| Memory | 3.5 GB, or 9.3 GB with tests | Not measured | The same as A, for each developer |
| Agents use | Graphify's ready-made tools | Our own queries and a Neo4j MCP server | Graphify's ready-made tools |
| Custom queries and browsing | No | Yes | No |
| Work to build | Small | Large | Smallest |
| Main risk | Many users at once is untested | Graphify's export does not suit this size | Heavy on laptops |

**Recommendation: A**, with C as a pilot because it needs no server. B is worth its cost only if people need to write their own graph queries.

For A, set an access key and keep the server on the internal network. Without a key, it accepts anyone who can reach it.

Two questions would settle the setup:

- Can the machine that builds the index reach the internal network?
- May every developer see the structure of all repositories? Anyone who can query the index can see it, even for repositories they cannot open.

## Current claims

### IX8. Small indexes stay fresh, large ones do not
- **Claim:** One repository of 3,500 to 4,500 Java files took about a minute to index and 17 to 39 seconds to update. Updating an index of 39,000 files after one small change took over 4 minutes and 13 GB of memory, and a second attempt ran out of memory.
- **Source:** S131 (2026-12-26)
- **Evidence:** our own test on 42 public Java repositories, with 4 processors and 15 GB of memory. Times are approximate.
- **Applies to:** Graphify 0.9.133
- **Recheck by:** 2027-01-26

### IX9. A nightly rebuild of 42 repositories is practical
- **Claim:** Main code alone, about 5 million lines, took 9 minutes and 3.6 GB of memory. With tests it took 30 minutes and 8.4 GB. The compressed files were 74 MB and 146 MB.
- **Sources:** S131 (2026-12-26), S132 (undated)
- **Evidence:** the same test. GitHub's standard Linux runner for private repositories has 8 GB, so only the version without tests should fit. We have not run it there.
- **Watch out for:** without tests, the index cannot say which tests in other repositories are affected. Graphify also refuses graph files above 512 MB until `GRAPHIFY_MAX_GRAPH_BYTES` is raised, and both versions exceed that.
- **Recheck by:** 2027-01-26

### IX10. MCP answers relationship questions quickly at this size
- **Claim:** "What is affected" took under 0.3 seconds over MCP, or about 1 second with tests. Free-text questions took 7 to 43 seconds. The same questions on the command line took 20 to 70 seconds, measured without tests.
- **Source:** S131 (2026-12-26)
- **Evidence:** the same test, with one user at a time
- **What to do:** let agents ask about named classes, and avoid free-text questions on the shared index.
- **Recheck by:** 2027-01-26

### IX11. Graphify's Neo4j export does not suit a large shared index
- **Claim:** It sends one statement for each node and link, and it never removes deleted code. The test graph had about 470,000 nodes and 1.9 million links, so a shared database would need our own import.
- **Source:** S131 (2026-12-26)
- **Evidence:** read from Graphify's code, not run
- **Recheck by:** 2027-01-26

## Gaps

- Nothing was tested on company code, on Windows or Bazzite, inside Droid, or on a GitHub runner.
- Several people using one MCP server at once is untested.
- Whether agents do better work with these indexes is unknown.
