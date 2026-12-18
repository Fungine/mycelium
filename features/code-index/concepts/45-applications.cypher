// Applications. Idempotent (MERGE). Param $apps = [{name, artifacts: ["g:a", ...], packaging}] (validated and converted from applications.yml by load.sh).
// Produces:
//   (:Maven:Pom)-[:DEPENDS_ON_ARTIFACT {scope, declaredVersion}]->(:Maven:Pom): jQA has no artifact->artifact edge, so derive one from the declared
//     (Pom)-[:DECLARES_DEPENDENCY]->(:Dependency)-[:TO_ARTIFACT]->(:Artifact {group, name, version}) by matching the target on groupId:artifactId (version-agnostic, HEAD slice).
//     declaredVersion = the version jQA models on the dependency's artifact (as in the consumer pom, after jQA's property interpolation); scope defaults to 'compile'.
//   (:Application {name, packaging})-[:ASSEMBLES]->(:Artifact): the artifact the pom of each seed g:a DESCRIBES. Unmatched seeds create the Application but no edge (load.sh warns).
//   Inherited coordinates: jQA stores Pom.groupId/version (and the described Artifact's group/version) as NULL when the pom inherits them from <parent>
//     (verified on the live graph; (Pom)-[:HAS_PARENT]->(Artifact {group, name, version}) carries the explicit parent coordinates). Statement 1 fills them in from the parent.
// Shortcut: only the immediate parent's coordinates are used (enough: <parent> always spells groupId and version); heuristic application proposals are out of scope.
MATCH (p:Pom)-[:HAS_PARENT]->(pa:Artifact) WHERE p.groupId IS NULL OR p.version IS NULL
SET p.groupId = coalesce(p.groupId, pa.group), p.version = coalesce(p.version, pa.version)
WITH p MATCH (p)-[:DESCRIBES]->(a:Artifact)
SET a.group = coalesce(a.group, p.groupId), a.version = coalesce(a.version, p.version);

MATCH (p:Pom)-[:DECLARES_DEPENDENCY]->(d)-[:TO_ARTIFACT]->(a:Artifact)
MATCH (q:Pom {groupId: a.group, artifactId: a.name}) WHERE q <> p
MERGE (p)-[r:DEPENDS_ON_ARTIFACT {scope: coalesce(d.scope, 'compile')}]->(q)
SET r.declaredVersion = a.version;

UNWIND $apps AS app
MERGE (ap:Application {name: app.name}) SET ap.packaging = app.packaging
WITH ap, app UNWIND app.artifacts AS ga
MATCH (:Pom {groupId: split(ga, ':')[0], artifactId: split(ga, ':')[1]})-[:DESCRIBES]->(a:Artifact)
MERGE (ap)-[:ASSEMBLES]->(a);
