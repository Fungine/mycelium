# code-index

Shared code index: jQAssistant scans → Neo4j. Local pilot runs on rootless Podman.

## Setup

```
cp podman/.env.example podman/.env      # then edit the passwords (gitignored)
# first start only: the read-only flag blocks creation of the `neo4j` database, so bootstrap without it
READER_READONLY= podman compose -f podman/compose.yaml up -d neo4j-reader
# wait until `podman exec neo4j-reader cypher-shell -u neo4j -p <pw> "RETURN 1"` works, then lock it:
podman compose -f podman/compose.yaml up -d --force-recreate neo4j-reader
bats tests/env.bats
```

Containers: `neo4j-reader` (ports 7474/7687), `neo4j-writer` (profile `load`, 7688), `neo4j-graphify` (profile `pilot`, 7689). All ports bind to `127.0.0.1` only.

## Reader read-only setting

Neo4j 5.26 key: `server.databases.read_only=neo4j` (env `NEO4J_server_databases_read__only`).
`server.databases.default_to_read_only=true` does **not** work here: it also makes `system` read-only, so the initial password is never applied and every login fails.
The reader's data is replaced only by an offline `neo4j-admin database load`, which works on a read-only database.

Other reader settings: procedure allowlist `apoc.meta.*` (so `apoc.version()` is blocked; tests use `apoc.meta.schema()`), `db.transaction.timeout=30s`.

## Local run (daily loop)

```
podman compose -f podman/compose.yaml up -d neo4j-reader
scripts/build.sh  --repos fixtures/index-repos.fixture.yml --out out --store tmp/store   # your real list: index-repos.yml (create it, see rollout.md)
scripts/load.sh   --in out --repos fixtures/index-repos.fixture.yml --apps fixtures/applications.fixture.yml   # writer -> sanitize gate -> offline dump to the `dumps` volume
scripts/swap.sh                                                              # stop reader, back up, neo4j-admin load, restart read-only
```

`build.sh` exits 3 when some repo is `missing` (no build, no last-good copy); the others are still built. `load.sh` exits 4 when another load holds `tmp/load.lock`.

`swap.sh` exit codes: 5 = dump missing/empty (reader untouched), 6 = load failed (reader restarted on its previous data; a fresh reader volume has no backup to restore), 4 = a load is running, 7 = restore failed or the reader came back not read-only (reader stopped or in unknown state: manual action). `--dump` must be `/dumps/<name>.dump`.
A failed load never touches the previous `neo4j.dump` (written to a temp dir, then renamed).

Features: [docs/features.md](docs/features.md). Architecture and key decisions: [docs/architecture.md](docs/architecture.md).
MCP read-only access for agents: [docs/mcp.md](docs/mcp.md).
Rollout (CI workflows, Quadlet units): [docs/rollout.md](docs/rollout.md).
Review of 2026-12-26 (known issues, what to keep, requirements for a new version): [docs/review-2026-12-26.md](docs/review-2026-12-26.md).
