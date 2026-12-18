// name: apps-containing-artifact
// params: artifactId (Maven artifactId; matches the artifact itself or any pom declaring a dependency on it)
// returns: application -- applications whose assembled pom reaches the artifact via compile/runtime Maven dependencies, transitively (<= 10 hops through DEPENDS_ON_ARTIFACT)
MATCH (app:Application)-[:ASSEMBLES]->(:Artifact)<-[:DESCRIBES]-(root:Pom)
MATCH path = (root)-[:DEPENDS_ON_ARTIFACT*0..10]->(p:Pom)
WHERE all(r IN relationships(path) WHERE r.scope IN ['compile', 'runtime'])
  AND (p.artifactId = $artifactId OR EXISTS { MATCH (p)-[:DECLARES_DEPENDENCY]->(d)-[:TO_ARTIFACT]->(:Artifact {name: $artifactId}) WHERE coalesce(d.scope, 'compile') IN ['compile', 'runtime'] })
RETURN DISTINCT app.name AS application
ORDER BY application
