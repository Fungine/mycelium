# Graphify index (deferred, design-only)

Status: **deferred**, by user decision on 2026-12-18. The design is kept; nothing is implemented.

- Primary index: jQAssistant + Neo4j ([`features/code-index`](../code-index/README.md))
- Research from 2026-12-26 on which role suits each tool: [comparison](docs/comparison-2026-12-26.md)

## When to pick it up again

- Approval **A1** (GPL tools, internal use) is refused. Graphify (MIT/Apache) then becomes the primary index candidate.
- The **jQAssistant TypeScript plugin spike** (pilot Task 12) fails. Graphify then becomes the Angular indexer.
- A bake-off is wanted after the jQAssistant pilot.

## What the work would be

- A `neo4j-graphify` container. It is already defined in `features/code-index/podman/compose.yaml` under profile `pilot`, on `127.0.0.1:7689`.
- `features/code-index/scripts/graphify-load.sh --in <out-dir>`, which runs `graphify <repo> --update` with no LLM and pushes to `:7689`, labelling nodes `:Graphify` with `repo`.
- `features/code-index/queries/graphify/impact-of-type.cypher` and `tests-touching-type.cypher`, with the same names, parameters and columns as the jQAssistant versions.
- `query.sh --backend graphify`, which switches the query folder and the container.
- Bake-off columns in `docs/bakeoff.md`: recall on the incident replay, run time, store size, upkeep, and tokens per answer.

First check before any work: Graphify's Java support, and its exact push and label flags.
