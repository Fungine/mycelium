// name: callers-of-endpoint
// params: path (HTTP path; normalised like the extractors: one leading slash, no trailing slash, any {var} segment -> {*})
// returns: side, repo, caller, line -- side=java: declaring type FQN#method (line = method's first line); side=angular: TsFile path + call line, matched by a Java endpoint (same path, same method or 'ANY'); side=angular-unmatched: no such Java endpoint.
WITH [s IN split($path, '/') WHERE s <> ''] AS segs
WITH CASE WHEN size(segs) = 0 THEN '/' ELSE reduce(r = '', s IN segs | r + '/' + CASE WHEN s STARTS WITH '{' THEN '{*}' ELSE s END) END AS p
CALL {
  WITH p
  MATCH (a:Artifact)-[:CONTAINS]->(t:Type)-[:DECLARES]->(m:Method)-[:SERVES]->(:Endpoint {path: p})
  WHERE NOT t:Test
  RETURN DISTINCT 'java' AS side, a.repo AS repo, t.fqn + '#' + m.name AS caller, m.firstLineNumber AS line
  UNION
  WITH p
  MATCH (f:TsFile)-[c:CALLS]->(:Endpoint {path: p})
  RETURN DISTINCT CASE WHEN EXISTS { MATCH (:Method)-[:SERVES]->(j:Endpoint {path: p}) WHERE j.method IN [c.method, 'ANY'] }
    THEN 'angular' ELSE 'angular-unmatched' END AS side, f.repo AS repo, f.path AS caller, c.line AS line
}
RETURN side, repo, caller, line ORDER BY side, repo, caller, line
