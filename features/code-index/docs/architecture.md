# Architecture and key decisions

How the code index is put together, and why. Features: [features.md](features.md).

## Overview

```
 index-repos.yml ──► BUILD (untrusted)               LOAD (trusted)                       PUBLISH
                     build.sh, per repo              load.sh                              swap.sh
                     • mvn -DskipTests install       • validate every input               • stop reader, back up
                     • gitleaks → delete hits        • jQA scan → neo4j-writer            • neo4j-admin load
                     • Angular: endpoint extractor   • Resolve + concepts 20–45           • restart read-only,
                     • last-good store fallback      • health (IndexRun)                    assert read-only
                     → out/<repo>/build.tar.gz       • 90-sanitize → audit GATE
                       + status.json                 • offline atomic dump ──► /dumps/neo4j.dump ──► neo4j-reader
                     no Neo4j credentials            runs no repo code                     127.0.0.1:7687
                                                                                                │
                                         agents (MCP read-only) · scripts/query.sh <name> ◄─────┘
```

| Component | Where | Role |
|---|---|---|
| `build.sh` | runs repo code | Builds each repo and stages `classes/`, `test-classes/`, poms (all modules) and Angular `src/` + `endpoints.json`. Writes `status.json` (`fresh`, `stale`, `missing` or `excluded`). |
| `load.sh` | trusted | Validates inputs, scans with jQAssistant into the writer, runs concepts, writes health, runs the sanitize gate, then dumps. |
| `concepts/NN-*.cypher` | writer | Graph enrichment, run in lexical order: 20 Spring XML, 30 test links, 40 Java endpoints, 41 TypeScript endpoints, 45 applications, 90 sanitize. |
| `queries/*.cypher` | reader | Named, header-documented questions that agents call by name. |
| `swap.sh` | host | Replaces the reader's data offline, with backup and rollback. |
| `podman/` | host | `compose.yaml` for the local pilot; `quadlet/` units for the team VM. |
| `.github/workflows/` (dormant until moved to the repo root) | CI | `index-build` (clone, then build), `index-load` (self-hosted index host), `lint`. |

## Trust boundaries
1. **Repo code is untrusted.** It runs only in `build.sh` (Maven plugins, tests at build time), which never sees Neo4j credentials.
2. **Build output is untrusted input to the load.** `load.sh` checks:
   - `status.json`: its shape, the state value, that `.repo` equals the directory name and is listed in `--repos`, and that `builtAt` looks like a timestamp;
   - `endpoints.json`: its schema;
   - the apps file: its shape;
   - module paths: no `,` or `..`;
   - the tarball: no symlinks or special files.

   Values reach Cypher only as parameters, never in the query text.
3. **Only sanitized data leaves the writer.** The gate runs before the dump, and the reader is replaced only from that dump.
4. **Agents get only the reader password.** The reader is read-only, allows only `apoc.meta.*` procedures, has a 30s transaction timeout, and binds to 127.0.0.1.

## Key decisions

| # | Decision | Why | Alternatives / cost |
|---|---|---|---|
| D1 | **jQAssistant + Neo4j CE**, GPL, internal use only (approval A1) | Deterministic, plugin-based scans of bytecode, Maven and XML; Cypher concepts; free. | Graphify is kept as a design only. The GPL tools are never shipped in a product. |
| D2 | **A shared running Neo4j instead of loading a graph each run** | A 2 GB graph was slow to load on every use; one shared index serves the whole team. | Needs a host (team VM, approval A5). |
| D3 | **Writer/reader split; the reader is replaced only by offline `neo4j-admin` dump/load** | Readers never see a half-built or unsanitized graph; swaps are atomic with rollback. | A short reader outage per swap. |
| D4 | **Read-only via `server.databases.read_only=neo4j`** | `default_to_read_only` also locked the `system` database and broke login on 5.26. | A fresh reader volume needs a one-time bootstrap without the flag. |
| D5 | **Build/load trust split** (see Trust boundaries) | Repo code can be hostile or simply buggy; credentials and the shared graph must be out of its reach. | Two steps and an artifact hand-off. |
| D6 | **The graph stores keys and structure, never values** | It is shared with every engineer and with an LLM. | Annotation literals are kept as structure (a secret in an annotation default would survive). Java constants are stripped. |
| D7 | **The sanitize check is a generic key-allowlist gate that fails closed** | It catches value kinds nobody thought of, instead of re-checking the sanitizer's own rules. | Real repos will stop loads until each new key is classified. The allowlists are duplicated on purpose between the sanitizer and the audit. |
| D8 | **A full rebuild every night (`scan.reset`), not incremental** | Simple and always consistent. | No run history in the graph. Fine at pilot scale. |
| D9 | **Last-good build cache with explicit states** | One broken repo must not blank its part of the index; health shows what is stale. | Restricted repos are never served from the cache and ship as poms only. |
| D10 | **`mvn install` in the build** | Siblings built later in the same run can resolve earlier ones, as Nexus would. | CI builds each repo on a fresh runner, so SNAPSHOT/Nexus resolution there is an **open decision** (approval A7, see rollout.md). |
| D11 | **Spring XML modelled with our own concepts on jQA's generic XML model** | Mostly XML test contexts; we need imports across repos, mocks and scans, with distances. | `may-load` and `certain` links are reported separately. Matching XML locations by path suffix can over-match. |
| D12 | **Endpoint bridge through a small grep extractor, not a TypeScript parser** | Cheap, deterministic, and gives the same output on every machine. GNU grep only, after ripgrep produced different results. | Multi-line and variable URLs are skipped and counted. The TypeScript plugin trial is parked. |
| D13 | **Artifacts matched version-agnostic by `groupId:artifactId`, inherited coordinates filled from the parent pom, closure bounded at 10 hops** | HEAD-slice questions shouldn't depend on versions; most real modules inherit their `groupId`. | Parent inheritance is followed one level. Version pins are shown in `declaredVersion`. |
| D14 | **Applications come from a team-maintained seed list, not heuristics** | Correctness beats guessing which artifacts are deployables. | Needs upkeep; an unmatched seed logs a warning. |
| D15 | **Named queries with headers; agents call them by name** | Stable contract, reviewable Cypher, the same answers through CLI and MCP. | — |
| D16 | **MCP server: `mcp-neo4j-cypher` (MIT), not `neo4j/mcp` (GPL-3.0)** | Licence; it needs only `apoc.meta.schema`, which the allowlist already permits. | You register it yourself; no Claude config is changed for you. |
| D17 | **Credentials go through the environment, never argv; large JSON parameters go through cypher-shell stdin (`:param`), escaped so U+2028/2029/0085 can't split a line** | `ps` exposure; the 128 KiB per-argument limit; one bad character must not kill a nightly load. | — |
| D18 | **Rootless Podman: compose locally, Quadlet on the VM; an `svc` helper switches between them (`INDEX_RUNTIME`)** | Same scripts in both places; no root daemon. | The Quadlet path is untested until the VM exists. |
| D19 | **CI: the clone job holds the token; the build job has no secrets** | Step-scoped secrets stay readable on hosted runners. The clone job uses a host-scoped header, Git LFS off, `.git` and symlinks removed, gitleaks, and restricted repos reduced to poms. | Source moves between jobs as an artifact kept for 1 day. |
| D20 | **`index-load` runs only for trusted runs** | `workflow_run` matches by workflow name, so any branch or fork could otherwise publish to the reader. The run must be `index-build.yml` from the same repo and the default branch, triggered by schedule or dispatch. The repos file must be byte-identical to a committed one, and GitHub environments guard the secrets and the runner. | A fixture load on the index host needs `ALLOW_FIXTURE_LOAD=true`. |
| D21 | **Fixture repos reproduce the incident; bats tests run against real containers** | Proves the whole pipeline end to end, including the XML-context incident. | About 10 minutes per suite run; the fixture CI job must never run on the index host. |

## Open items
- SNAPSHOT/Nexus resolution in CI (D10, approval A7).
- First real-repo load (Task 15): extend sanitize step 5 as the gate reports keys.
- Everything else: [followups.md](followups.md).
