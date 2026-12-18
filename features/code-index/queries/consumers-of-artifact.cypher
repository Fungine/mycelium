// name: consumers-of-artifact
// params: groupId, artifactId (Maven coordinates, version-agnostic)
// returns: repo, module, declaredVersion -- poms (any scope, test included) that declare a dependency on the artifact; module = consumer pom artifactId; declaredVersion = version jQA models for that declaration
MATCH (p:Pom)-[:DECLARES_DEPENDENCY]->(:Dependency)-[:TO_ARTIFACT]->(a:Artifact {group: $groupId, name: $artifactId})
RETURN DISTINCT p.repo AS repo, p.artifactId AS module, a.version AS declaredVersion
ORDER BY repo, module, declaredVersion
