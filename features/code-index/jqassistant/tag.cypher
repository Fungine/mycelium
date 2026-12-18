// Tags nodes created by the scan just finished (repo IS NULL). params: repo, commit, state
MATCH (a:Artifact:Directory) WHERE a.repo IS NULL AND a.fileName ENDS WITH '/test-classes'
SET a.test = true
WITH a MATCH (a)-[:CONTAINS*]->(t:Type) SET t:Test;
MATCH (a:Artifact:Directory) WHERE a.repo IS NULL
SET a.module = CASE WHEN a.fileName ENDS WITH '/test-classes' THEN 'test-classes' ELSE 'classes' END, a.fileName = a.module;
MATCH (p:Pom) WHERE p.repo IS NULL SET p.fileName = '/pom.xml';  // no host paths in the graph
MATCH (n) WHERE (n:Artifact OR n:File) AND n.repo IS NULL
SET n.repo = $repo, n.commit = $commit, n.state = $state, n.stale = ($state = 'stale');
