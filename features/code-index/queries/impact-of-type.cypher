// name: impact-of-type
// params: fqn (fully qualified type name, e.g. com.acme.notify.TradingNotificationService)
// returns: repo, module, fromType, relation -- inbound DEPENDS_ON / INVOKES from other artifacts; single row repo='not-in-index' if the FQN has no type in any scanned artifact
MATCH (owner:Artifact)-[:CONTAINS]->(t:Type {fqn: $fqn})
MATCH (t)<-[r:DEPENDS_ON]-(c:Type)<-[:CONTAINS]-(ca:Artifact)
WHERE ca <> owner
RETURN ca.repo AS repo, ca.module AS module, c.fqn AS fromType, 'DEPENDS_ON' AS relation
UNION
MATCH (owner:Artifact)-[:CONTAINS]->(t:Type {fqn: $fqn})-[:DECLARES]->(:Method)<-[:INVOKES]-(:Method)<-[:DECLARES]-(c:Type)<-[:CONTAINS]-(ca:Artifact)
WHERE ca <> owner
RETURN ca.repo AS repo, ca.module AS module, c.fqn AS fromType, 'INVOKES' AS relation
UNION
OPTIONAL MATCH (:Artifact)-[:CONTAINS]->(t:Type {fqn: $fqn})
WITH count(t) AS n WHERE n = 0
RETURN 'not-in-index' AS repo, null AS module, null AS fromType, null AS relation
