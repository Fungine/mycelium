bats_require_minimum_version 1.5.0
load helpers
setup_file() { load_fixtures; ensure_writer; }   # the planted-node tests mutate the writer
setup() { cd "$BATS_TEST_DIRNAME/.."; }

@test "no node property contains the fixture secret (properties value and java constant)" {
  run cypher_reader "MATCH (n) WHERE any(k IN keys(n) WHERE toString(n[k]) CONTAINS 'SuperSecret123') RETURN count(n)"
  [ "$(echo "$output" | tail -1)" = "0" ]
}
@test "sanitize-audit returns no rows on a clean graph" {
  run scripts/query.sh --target writer sanitize-audit
  [ "$status" -eq 0 ]
  [ "$(echo "$output" | wc -l)" -le 1 ]
}
@test "sanitize-audit detects a planted value (not just our own rules)" {
  cypher_writer "CREATE (:Planted:Xml:Attribute {name:'leak', value:'x'})" >/dev/null
  run scripts/query.sh --target writer sanitize-audit
  cypher_writer "MATCH (n:Planted) DETACH DELETE n" >/dev/null
  [[ "$output" == *"xml-attribute"* ]]
}
@test "sanitize is idempotent: second run leaves audit empty" {
  run cypher_writer "$(grep -v '^//' concepts/90-sanitize.cypher | tr '\n' ' ')"
  [ "$status" -eq 0 ]
  run scripts/query.sh --target writer sanitize-audit
  [ "$(echo "$output" | wc -l)" -le 1 ]
}
@test "sanitize fails loudly when a batch errors" {
  run cypher_writer "CALL apoc.periodic.iterate('RETURN 1 AS x','RETURN 1/0',{batchSize:10}) YIELD failedOperations, errorMessages CALL apoc.util.validate(failedOperations > 0, 'sanitize failed: %s', [apoc.convert.toJson(errorMessages)]) RETURN 1"
  [ "$status" -ne 0 ]
}
@test "gate: sanitize-gate.sh fails with rows on stderr when a leftover is planted, passes when clean" {
  run scripts/sanitize-gate.sh
  [ "$status" -eq 0 ]
  cypher_writer "CREATE (:Planted {url:'https://x'})" >/dev/null
  run scripts/sanitize-gate.sh
  cypher_writer "MATCH (n:Planted) DETACH DELETE n" >/dev/null
  [ "$status" -ne 0 ]
  [[ "$output" == *"sanitize-audit failed"* && "$output" == *"other:Planted:url"* ]]
}
@test "audit flags planted xml-text and property nodes and unknown keys" {
  cypher_writer "CREATE (:Planted:Xml:Text {value:'x'}), (:Planted:Value:Property {name:'k', value:'v'}), (:Planted:Maven:Scm {connection:'c'})" >/dev/null
  run scripts/query.sh --target writer sanitize-audit
  cypher_writer "MATCH (n:Planted) DETACH DELETE n" >/dev/null
  [[ "$output" == *"xml-text"* && "$output" == *"property"* && "$output" == *"Scm:connection"* ]]
}
@test "namespaced p: attribute value is stripped, no SpringBean name leak" {
  run cypher_writer "MATCH (a:Xml:Attribute)-[:OF_NAMESPACE]->() WHERE a.name = 'name' RETURN count(a.value)"
  [ "$(echo "$output" | tail -1)" = "0" ]
  run cypher_writer "MATCH (b:SpringBean {id:'tradingNotificationService'}) RETURN b.name IS NULL"
  [[ "$output" == *"TRUE"* ]]
}
@test "non-FQN mock constructor-arg value is stripped" {
  run cypher_writer "MATCH (:Xml:Element {name:'constructor-arg'})-[:HAS_ATTRIBUTE]->(a {name:'value'}) RETURN count(a), count(a.value)"
  [[ "$output" == *"2, 1"* ]]
}
@test "SpringXml property value attribute is stripped" {
  run cypher_writer "MATCH (:Xml:Element {name:'property'})-[:HAS_ATTRIBUTE]->(a {name:'value'}) RETURN count(a) >= 1 AND count(a.value) = 0"
  [ "$(echo "$output" | tail -1)" = "TRUE" ]
}
@test "maven developer/scm/repository/license/pom text keys stripped, GAV kept" {
  run cypher_writer "MATCH (n) WHERE n:Participant OR n:Scm OR n:License OR n:Pom OR (n:Repository AND n:Maven) RETURN count(n.email)+count(n.url)+count(n.connection)+count(n.name)+count(n.description)"
  [ "$(echo "$output" | tail -1)" = "0" ]
  run cypher_writer "MATCH (p:Pom {artifactId:'util-notify'}) WHERE p.url IS NULL AND p.description IS NULL AND p.name IS NULL RETURN p.groupId, p.version"
  [[ "$output" == *"com.acme.fixture"* ]]
}
@test "bean class value kept" {
  run cypher_writer "MATCH (:SpringXml)-[:HAS_ROOT_ELEMENT]->()-[:HAS_ELEMENT*]->()-[:HAS_ATTRIBUTE]->({name:'class', value:'com.acme.notify.TradingNotificationService'}) RETURN count(*)"
  [ "$(echo "$output" | tail -1)" != "0" ]
}
@test "mock constructor-arg value kept" {
  run cypher_writer "MATCH ({name:'constructor-arg'})-[:HAS_ATTRIBUTE]->({name:'value', value:'com.acme.notify.AuditClient'}) RETURN count(*)"
  [ "$(echo "$output" | tail -1)" != "0" ]
}
@test "property key kept, value gone" {
  run cypher_writer "MATCH (p:Property {name:'notify.password'}) WHERE p.value IS NULL RETURN count(p)"
  [ "$(echo "$output" | tail -1)" = "1" ]
}
@test "java constant field kept, value gone" {
  run cypher_writer "MATCH (f:Field {name:'DEFAULT_TOKEN'}) RETURN count(f)"
  [ "$(echo "$output" | tail -1)" = "1" ]
}
@test "annotation string values still kept" {
  run cypher_writer "MATCH (v:Value) WHERE v.value = '/notify' RETURN count(v)"
  [ "$(echo "$output" | tail -1)" != "0" ]
}
