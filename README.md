# mycelium

Tooling for understanding and safely changing a large legacy Java/Maven/Spring estate (many util/API repos, Spring XML test contexts, an Angular UI).

## Features

| Feature | Status | What it does |
|---|---|---|
| [`features/code-index`](features/code-index/README.md) | Pilot, built and tested on fixture repos | One shared, read-only Neo4j graph of every repo (jQAssistant scans). Answers: who depends on this type, which tests (in any repo) may break, which apps ship this artifact, which UI calls hit this endpoint. Values are stripped before publishing; agents query it through MCP. |
| [`features/graphify-index`](features/graphify-index/README.md) | Design only, deferred | Alternative LLM-free Graphify index, kept for a later bake-off. |
| [`features/ai-encyclopedia`](features/ai-encyclopedia/README.md) | First version, 2026-12-26 | Dated, sourced knowledge base on agentic programming: workflows, agent loops with design checks, skills, architecture and DDD validation, formatting, safety, cost and evidence. |

Start with [features/code-index/docs/features.md](features/code-index/docs/features.md) and [architecture.md](features/code-index/docs/architecture.md).

## Licences

The pilot uses jQAssistant and Neo4j Community Edition (GPL) as **internal tools only**; nothing GPL is shipped in a product. The MCP server it recommends, `mcp-neo4j-cypher`, is MIT.
