load helpers

setup_file() { wait_for_reader; }

@test "reader answers" {
  run cypher_reader "RETURN 1 AS ok"
  [ "$status" -eq 0 ]; [[ "$output" == *"1"* ]]
}
@test "reader rejects writes" {
  run cypher_reader "CREATE (:Probe)"
  [ "$status" -ne 0 ]
}
# apoc.version() is outside apoc.meta.* and blocked by the allowlist
@test "APOC meta is available on reader" {
  run cypher_reader "CALL apoc.meta.schema() YIELD value RETURN value"
  [ "$status" -eq 0 ]
}
@test "non-allowlisted procedure is blocked on reader" {
  run cypher_reader "CALL apoc.load.json('https://example.com') YIELD value RETURN value"
  [ "$status" -ne 0 ]
}
@test "reader ports bound to localhost only" {
  run podman port neo4j-reader
  [[ "$output" != *"0.0.0.0"* ]]
}
