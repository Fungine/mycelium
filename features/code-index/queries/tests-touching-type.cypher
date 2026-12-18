// name: tests-touching-type
// params: fqn (fully qualified type name, e.g. com.acme.notify.TradingNotificationService)
// returns: repo, testClass, link (certain|may-load), via (bytecode|xml-mock|xml-context|scan), distance (IMPORTS hops; null for certain) -- certain first; single row repo='not-in-index' if the FQN has no type in any scanned artifact
CALL {
  MATCH (x:Type {fqn: $fqn})<-[:TESTS_OR_MOCKS]-(t:Test)<-[:CONTAINS]-(a:Artifact)
  RETURN a.repo AS repo, t.fqn AS testClass, 'certain' AS link, 'bytecode' AS via, null AS distance
  UNION
  MATCH (x:Type {fqn: $fqn})<-[:MOCKS]-(:SpringXml)<-[:IMPORTS*0..10]-(:SpringXml)<-[:CONFIGURED_BY]-(t:Test)<-[:CONTAINS]-(a:Artifact)
  RETURN a.repo AS repo, t.fqn AS testClass, 'certain' AS link, 'xml-mock' AS via, null AS distance
  UNION
  MATCH (x:Type {fqn: $fqn})<-[r:CONTEXT_MAY_LOAD]-(t:Test)<-[:CONTAINS]-(a:Artifact)
  RETURN a.repo AS repo, t.fqn AS testClass, 'may-load' AS link, r.via AS via, r.distance AS distance
  UNION
  OPTIONAL MATCH (:Artifact)-[:CONTAINS]->(t:Type {fqn: $fqn})
  WITH count(t) AS n WHERE n = 0
  RETURN 'not-in-index' AS repo, null AS testClass, null AS link, null AS via, null AS distance
}
RETURN repo, testClass, link, via, distance
ORDER BY link, distance, testClass
