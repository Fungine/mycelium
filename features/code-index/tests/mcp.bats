# Reader-side guarantees the MCP server relies on (no MCP involved). Skips if the reader is not running.
load helpers
setup() {
  podman ps --format '{{.Names}}' 2>/dev/null | grep -qx neo4j-reader || skip "neo4j-reader container not running"
}

@test "reader allows apoc.meta.schema (needed by get_neo4j_schema)" {
  run cypher_reader "CALL apoc.meta.schema({sample: 10}) YIELD value RETURN count(value)"
  [ "$status" -eq 0 ]
}
@test "reader refuses writes" {
  run cypher_reader "CREATE (:Probe)"
  [ "$status" -ne 0 ]
}
@test "reader blocks apoc procedures outside the allowlist" {
  run cypher_reader "RETURN apoc.version()"
  [ "$status" -ne 0 ]
}
