bats_require_minimum_version 1.5.0
load helpers
setup_file() { load_fixtures; }
setup() { cd "$BATS_TEST_DIRNAME/.."; }

@test "consumers-of-artifact finds trading-app pinning util-notify" {
  run scripts/query.sh consumers-of-artifact groupId=com.acme.fixture artifactId=util-notify
  [[ "$(csv_rows "$output")" == *"trading-app,trading-app,1.0.0-SNAPSHOT"* ]]
}
@test "apps-containing-artifact finds trading-app" {
  run scripts/query.sh apps-containing-artifact artifactId=util-notify
  [[ "$(csv_rows "$output")" == *"trading-app"* ]]
}
@test "Application assembles the war artifact" {
  run cypher_reader "MATCH (:Application {name:'trading-app', packaging:'war'})-[:ASSEMBLES]->(a:Artifact) RETURN a.name"
  [[ "$output" == *"trading-app"* ]]
}
@test "POST /api/trading/notify is served by TradeController" {
  run cypher_reader "MATCH (:Type {fqn:'com.acme.trading.TradeController'})-[:DECLARES]->(m:Method)-[:SERVES]->(:Endpoint {method:'POST', path:'/api/trading/notify'}) RETURN count(m)"
  [ "${lines[-1]}" = 1 ]
}
@test "path normalisation, arrays, method attribute, ANY" {
  run cypher_reader "MATCH (:Method)-[:SERVES]->(e:Endpoint) WHERE e.path STARTS WITH '/items' RETURN e.method + ' ' + e.path AS e ORDER BY e"
  [[ "$(csv_rows "$output")" == *'DELETE /items/all'* ]]
  [[ "$output" == *'"GET /items/{*}"'* ]]
  [[ "$output" == *'"GET /items/{*}/detail"'* ]]
}
@test "@RequestMapping without method attribute -> ANY" {
  run cypher_reader "MATCH (e:Endpoint) WHERE e.path = '/items/any' RETURN e.method"
  [[ "$output" == *'ANY'* ]]
}
@test "two-hop closure through an inherited-groupId module" {
  run scripts/query.sh apps-containing-artifact artifactId=util-base-core
  [[ "$(csv_rows "$output")" == *"trading-app"* ]]
  run cypher_reader "MATCH (:Pom {artifactId:'util-notify'})-[r:DEPENDS_ON_ARTIFACT]->(q:Pom {groupId:'com.acme.fixture', artifactId:'util-base-core', version:'2.1.0'}) RETURN count(r)"
  [ "${lines[-1]}" = 1 ]
}
@test "consumers of the inherited-groupId module" {
  run scripts/query.sh consumers-of-artifact groupId=com.acme.fixture artifactId=util-base-core
  [[ "$(csv_rows "$output")" == *"util-notify,util-notify,2.1.0"* ]]
}
@test "seed on an inherited-groupId module gets ASSEMBLES and no warning" {
  ensure_writer
  printf 'applications:\n  - {name: basey, artifacts: ["com.acme.fixture:util-base-core"], packaging: jar}\n' > "$BATS_TEST_TMPDIR/c.yml"
  run --separate-stderr scripts/load.sh --in "$OUT" --repos "$R" --apps "$BATS_TEST_TMPDIR/c.yml" --keep-writer
  [ "$status" -eq 0 ]; [[ "$stderr" != *WARNING* ]]
  run cypher_writer "MATCH (:Application {name:'basey'})-[:ASSEMBLES]->(a:Artifact {name:'util-base-core'}) RETURN count(a)"
  [ "${lines[-1]}" = 1 ]
}
@test "unmatched seed artifact warns but does not die" {
  ensure_writer
  printf 'applications:\n  - {name: ghost, artifacts: ["no.such:thing"], packaging: jar}\n' > "$BATS_TEST_TMPDIR/a.yml"
  run --separate-stderr scripts/load.sh --in "$OUT" --repos "$R" --apps "$BATS_TEST_TMPDIR/a.yml" --keep-writer
  [ "$status" -eq 0 ]; [[ "$stderr" == *"no.such:thing"* ]]
}
@test "malformed apps file dies" {
  printf 'applications:\n  - {name: x, artifacts: [], packaging: jar}\n' > "$BATS_TEST_TMPDIR/b.yml"
  run scripts/load.sh --in "$OUT" --repos "$R" --apps "$BATS_TEST_TMPDIR/b.yml" --keep-writer
  [ "$status" -ne 0 ]
}
