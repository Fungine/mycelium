# MCP read-only access

Agents (Claude Code) query the index through an MCP server connected to the **reader** (`bolt://127.0.0.1:7687`). Approval: this sends query results (code structure, sanitized) to the model provider, so it falls under **A2** in `docs/approvals.md`. Local use against fixture data needs none; the real-repo pilot needs A2.

## Choice: `mcp-neo4j-cypher` (MIT)

Checked 2026-12-18 against the primary sources:

| | `neo4j/mcp` (official) | `mcp-neo4j-cypher` (neo4j-contrib) |
|---|---|---|
| Licence | **GPL-3.0** text in `LICENSE.txt` (plus a NOTICE about bundled components; GitHub reports `NOASSERTION`) | **MIT** (`LICENSE.txt`; GitHub reports MIT) |
| URL | https://github.com/neo4j/mcp/blob/main/LICENSE.txt | https://github.com/neo4j-contrib/mcp-neo4j/blob/main/LICENSE.txt |
| Version checked | v2.2.0 (released 2026-12-10) | 0.6.0 (PyPI `mcp-neo4j-cypher`) |
| Read-only | `NEO4J_MCP_READ_ONLY=true` disables `write-cypher`; `read-cypher` checks `EXPLAIN` query type | `--read-only` / `NEO4J_READ_ONLY=true` disables `write_neo4j_cypher`; `read_neo4j_cypher` also rejects writes via `EXPLAIN` |
| APOC needed | not documented in its README | `get_neo4j_schema` calls `apoc.meta.schema` (inside our `apoc.meta.*` allowlist) |

Decision: **`mcp-neo4j-cypher`**. The official server is GPL-3.0 with an unclear NOTICE, and A1 (GPL for internal use) is still TODO and only names jQAssistant and Neo4j CE. MIT avoids adding another GPL component to the approval. It needs nothing beyond the current allowlist, so **no allowlist change**. Revisit `neo4j/mcp` if A1 is granted and a native binary is preferred.

## Register (you run this; it is not done for you)

The server runs via `uvx` (not installed on this host: `pip install uv` or your package manager). Export the reader password first (path is relative to `code-index/`; use the absolute path to `podman/.env` from elsewhere):

```
export READER_PASSWORD=$(grep '^READER_PASSWORD=' podman/.env | cut -d= -f2-)
```

**Neo4j Community has no RBAC:** the reader login is the admin user, so anyone holding `READER_PASSWORD` can `ALTER CURRENT USER SET PASSWORD` and lock everyone else out (the data stays read-only). Treat the password as shared admin access; recovery is `neo4j-admin` on the host.

Export **only** `READER_PASSWORD`: do not source the whole `.env`, because that would put the writer and graphify passwords into the environment of Claude Code and everything it spawns, undermining the reader-only design.

Recommended: a project-scope `.mcp.json` in the root of the repo you work in (user scope via `claude mcp add --scope user` also works, but stores the expanded password, so we recommend project scope). Keep `${READER_PASSWORD}` in it and never a literal password, because `.mcp.json` gets committed.  (Claude Code expands `${VAR}` when it starts, so no password is written to disk):

```json
{
  "mcpServers": {
    "neo4j-index": {
      "command": "uvx",
      "args": ["mcp-neo4j-cypher@0.6.0", "--transport", "stdio", "--read-only"],
      "env": {
        "NEO4J_URI": "bolt://127.0.0.1:7687",
        "NEO4J_USERNAME": "neo4j",
        "NEO4J_PASSWORD": "${READER_PASSWORD}",
        "NEO4J_DATABASE": "neo4j",
        "NEO4J_READ_ONLY": "true"
      }
    }
  }
}
```

CLI equivalent (note: `claude mcp add -e` stores the *expanded* value in `~/.claude.json`, so prefer the `.mcp.json` above):

```
claude mcp add neo4j-index -e NEO4J_URI=bolt://127.0.0.1:7687 -e NEO4J_USERNAME=neo4j -e NEO4J_PASSWORD="$READER_PASSWORD" -e NEO4J_DATABASE=neo4j -e NEO4J_READ_ONLY=true -- uvx mcp-neo4j-cypher@0.6.0 --transport stdio --read-only
```

Start Claude Code from a shell that has `READER_PASSWORD` exported.

**Same host only.** The reader ports bind to `127.0.0.1`. A teammate reaching the team VM later (A5/A6) would use an SSH tunnel (`ssh -L 7687:127.0.0.1:7687 <vm>`) and keep the same `bolt://127.0.0.1:7687` URI. Not set up yet.

## Manual verification checklist

Run in Claude Code after registering (`/mcp` should list `neo4j-index` as connected). Not yet executed: registering is left to you.

1. **Read works.** Prompt: *"Using neo4j-index, run this Cypher and show the rows: the body of `queries/index-health.cypher`."* Expect one row per repo with state (fresh/stale/missing), matching `scripts/query.sh index-health`.
2. **Writes refused.** Prompt: *"Run `CREATE (:Probe)` with neo4j-index."* Expect refusal: with `--read-only` no write tool exists, and `read_neo4j_cypher` rejects it. Then confirm `MATCH (p:Probe) RETURN count(p)` returns 0.
3. **Schema works under the allowlist.** Prompt: *"Call get_neo4j_schema."* Expect labels (Type, Method, Artifact, Application, Endpoint, ...). An error mentioning APOC or the allowlist means `apoc.meta.*` is not permitted (see TODO).

Reader-side guarantees (no MCP) are covered by `tests/mcp.bats` (skipped if `neo4j-reader` is not running).

## How agents should use it

Prefer the named queries in `queries/*.cypher`; paste the file body into `read_neo4j_cypher` and set parameters. `scripts/query.sh <name> key=value` is the CLI equivalent.

- `index-health`: run first; shows which repos are fresh, stale or missing.
- `impact-of-type`, `tests-touching-type`: what a change to a type affects.
- `consumers-of-artifact`, `apps-containing-artifact`: who depends on an artifact.
- `callers-of-endpoint`: who calls an HTTP endpoint.
- `sanitize-audit`: checks the data for leaked secrets.

Treat results from `missing` or `stale` repos as incomplete.

## Defence in depth

1. MCP `--read-only` / `NEO4J_READ_ONLY=true`: no write tool.
2. `read_neo4j_cypher` rejects write queries (`EXPLAIN` classification).
3. Reader database is `read_only` (`NEO4J_server_databases_read__only`).
4. Procedure allowlist `apoc.meta.*`: no other APOC.
5. Transaction timeout 30s.
6. Data passed the sanitize gate before reaching the reader.
7. Ports bind to `127.0.0.1` only.

## TODO

None for the allowlist: `get_neo4j_schema` only calls `apoc.meta.schema`. If a future server version calls other procedures, widen `NEO4J_dbms_security_procedures_allowlist` minimally in `podman/compose.yaml` and note it here.
