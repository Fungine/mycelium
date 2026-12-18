// Angular HTTP calls from the build step's endpoints.json (validated by load.sh, passed as $endpoints: [{repo, file, line, method, path}]). Idempotent (MERGE).
// Produces (:TsFile {repo, path})-[:CALLS {line, method}]->(:Endpoint {method, path}). Endpoint is MERGEd on {method, path}, so a call joins the Java endpoint (40-endpoints-java) on equal method+path.
// A Java Endpoint with method 'ANY' is NOT linked here: callers-of-endpoint resolves "ANY matches every method" at query time.
UNWIND $endpoints AS e
MERGE (f:TsFile {repo: e.repo, path: e.file})
MERGE (ep:Endpoint {method: e.method, path: e.path})
MERGE (f)-[:CALLS {line: e.line, method: e.method}]->(ep);
