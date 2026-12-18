bats_require_minimum_version 1.5.0
load helpers
setup_file() { load_fixtures; }
setup() { cd "$BATS_TEST_DIRNAME/.."; }

@test "test context imports main context across repos" {
  run cypher_reader "MATCH (a:SpringXml {path:'/test-notify-context.xml'})-[:IMPORTS]->(b:SpringXml {path:'/notify-context.xml'}) RETURN a.repo, a.test, b.repo, b.test"
  [[ "$output" == *'"trading-app", TRUE, "util-notify", FALSE'* ]]
}
@test "bean defined and typed" {
  run cypher_reader "MATCH (:SpringXml {path:'/notify-context.xml'})-[:DEFINES]->(b:SpringBean {id:'tradingNotificationService'})-[:OF_TYPE]->(t:Type) RETURN t.fqn"
  [[ "$output" == *"com.acme.notify.TradingNotificationService"* ]]
}
@test "component-scan creates SCANS to package" {
  run cypher_reader "MATCH (:SpringXml {path:'/notify-context.xml'})-[s:SCANS]->(p:Package) RETURN s.basePackage, p.fqn"
  [[ "$output" == *'"com.acme.notify.scan", "com.acme.notify.scan"'* ]]
}
@test "unresolved import kept" {
  run cypher_reader "MATCH (:SpringXml {path:'/common-context.xml'})-[:IMPORTS_UNRESOLVED]->(u:UnresolvedImport) RETURN u.location"
  [[ "$output" == *"classpath:does-not-exist.xml"* ]]
}
@test "placeholder import is unresolved, verbatim" {
  run cypher_reader "MATCH (:SpringXml)-[:IMPORTS_UNRESOLVED]->(u:UnresolvedImport) RETURN u.location"
  [[ "$output" == *'classpath:${env}-context.xml'* ]]
}
@test "placeholder base-package is kept as UnresolvedScan" {
  run cypher_reader "MATCH (:SpringXml {path:'/notify-context.xml'})-[:SCANS_UNRESOLVED]->(u:UnresolvedScan) RETURN u.basePackage"
  [[ "$output" == *'${scan.pkg}'* ]]
}
@test "test xml flagged test=true, main false" {
  run cypher_reader "MATCH (f:SpringXml:File) RETURN f.path, f.test ORDER BY f.path"
  [[ "$output" == *'"/test-notify-context.xml", TRUE'* ]]; [[ "$output" == *'"/notify-context.xml", FALSE'* ]]
}
@test "concepts are idempotent" {
  c() { cypher_writer "MATCH (n:SpringXml) WITH count(n) AS a MATCH (b:SpringBean) WITH a, count(b) AS b MATCH (u:UnresolvedImport) WITH a, b, count(u) AS u MATCH (s:UnresolvedScan) WITH a, b, u, count(s) AS s MATCH ()-[r:IMPORTS|DEFINES|SCANS|SCANS_UNRESOLVED|IMPORTS_UNRESOLVED|OF_TYPE]->() RETURN a, b, u, s, count(r)"; }
  ensure_writer
  before=$(c)
  NEO4J_USERNAME=neo4j NEO4J_PASSWORD="$WRITER_PASSWORD" podman exec -i -e NEO4J_USERNAME -e NEO4J_PASSWORD neo4j-writer cypher-shell --format plain < concepts/20-spring-xml.cypher >/dev/null
  [ "$before" = "$(c)" ]
}
