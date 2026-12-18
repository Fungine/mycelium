load helpers
setup_file() { load_fixtures; }
setup() { cd "$BATS_TEST_DIRNAME/.."; }

@test "second concurrent load fails fast" {
  mkdir -p tmp; exec 9>tmp/load.lock; flock -n 9
  run scripts/load.sh --in "$OUT" --repos "$R" --apps "$A" --keep-writer
  [ "$status" -eq 4 ]; [[ "$output" == *"load already running"* ]]
}
@test "missing repo is not scanned, others are" {
  run cypher_reader "MATCH (a:Artifact {repo:'broken-lib'}) RETURN count(a)"; [[ "$output" == *"0"* ]]
  run cypher_reader "MATCH (a:Artifact) WHERE a.repo IS NOT NULL RETURN DISTINCT a.repo ORDER BY a.repo"
  [[ "$output" == *"trading-app"* ]]; [[ "$output" == *"util-notify"* ]]
}
@test "every artifact and file node is tagged" {
  run cypher_reader "MATCH (n) WHERE (n:Artifact OR n:File) AND (n.repo IS NULL OR n.state IS NULL OR n.stale IS NULL OR n.commit IS NULL) RETURN count(n)"
  [[ "$output" == *"0"* ]]
  run cypher_reader "MATCH (a:Artifact {repo:'util-notify'}) RETURN DISTINCT a.state, a.stale"
  [[ "$output" == *"fresh"*"FALSE"* ]]
}
@test "test-classes are flagged and their types labelled :Test" {
  run cypher_reader "MATCH (a:Artifact {test:true})-[:CONTAINS]->(t:Type:Test {fqn:'com.acme.trading.TradeControllerTest'}) RETURN count(t)"
  [[ "$output" == *"1"* ]]
  run cypher_reader "MATCH (t:Type:Test {fqn:'com.acme.trading.TradeController'}) RETURN count(t)"
  [[ "$output" == *"0"* ]]
}
@test "generic spring XML is scanned as XML documents" {
  run cypher_reader "MATCH (d:Xml:Document)-[:HAS_ROOT_ELEMENT]->(e:Xml:Element) RETURN count(e)"
  [ "${lines[-1]}" -ge 1 ]
}
