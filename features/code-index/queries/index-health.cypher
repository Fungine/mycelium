// name: index-health
// params: none
// returns: runId, finishedAt, repo, state, commit, builtAt -- one row per repo scanned by the latest IndexRun (by startedAt); state = fresh | stale | missing | excluded; timestamps are ISO-8601 UTC strings
MATCH (r:IndexRun) WITH r ORDER BY r.startedAt DESC LIMIT 1
MATCH (r)-[s:SCANNED]->(p:Repo)
RETURN r.id AS runId, r.finishedAt AS finishedAt, p.name AS repo, s.state AS state, s.commit AS commit, s.builtAt AS builtAt
ORDER BY repo
