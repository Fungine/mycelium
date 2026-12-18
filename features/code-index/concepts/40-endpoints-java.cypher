// Java REST endpoints. Idempotent (MERGE). Produces (:Method)-[:SERVES]->(:Endpoint {method, path}); Endpoint is shared (MERGE on {method, path}) so Angular calls (Task 11) join on it.
// Supports @RequestMapping (class + method; `method` attribute -> HTTP method(s), absent -> 'ANY'), @Get/Post/Put/Delete/PatchMapping; path from `value` or `path` (string or array: one Endpoint per combination).
// Path = class path + method path, one leading slash, no trailing slash, `{x}` / `{x:regex}` -> `{*}`. Class without mapping: method path alone.
// jQA model: (x)-[:ANNOTATED_BY]->(a)-[:OF_TYPE]->(at); (a)-[:HAS]->(v {name})-[:CONTAINS]->(e {name:'[i]', value}); enum element: (e)-[:IS]->(:Field {signature: "<enum type> <CONSTANT>"}).
// Shortcuts: @RequestMapping inherited from a superclass/interface is not followed; meta-annotations are ignored; one level of nested braces inside {x:regex} is understood; production types only (not :Test).
MATCH (t:Type)-[:DECLARES]->(m:Method) WHERE NOT t:Test
MATCH (m)-[:ANNOTATED_BY]->(a)-[:OF_TYPE]->(at:Type)
WHERE at.fqn IN ['org.springframework.web.bind.annotation.RequestMapping', 'org.springframework.web.bind.annotation.GetMapping', 'org.springframework.web.bind.annotation.PostMapping',
                 'org.springframework.web.bind.annotation.PutMapping', 'org.springframework.web.bind.annotation.DeleteMapping', 'org.springframework.web.bind.annotation.PatchMapping']
OPTIONAL MATCH (a)-[:HAS]->({name: 'method'})-[:CONTAINS]->()-[:IS]->(f:Field)
WITH t, m, a, at.fqn AS fqn, collect(DISTINCT split(f.signature, ' ')[-1]) AS ms
WITH t, m, a, CASE fqn WHEN 'org.springframework.web.bind.annotation.GetMapping' THEN ['GET'] WHEN 'org.springframework.web.bind.annotation.PostMapping' THEN ['POST']
    WHEN 'org.springframework.web.bind.annotation.PutMapping' THEN ['PUT'] WHEN 'org.springframework.web.bind.annotation.DeleteMapping' THEN ['DELETE']
    WHEN 'org.springframework.web.bind.annotation.PatchMapping' THEN ['PATCH'] ELSE CASE WHEN size(ms) > 0 THEN ms ELSE ['ANY'] END END AS methods
OPTIONAL MATCH (a)-[:HAS]->(pv) WHERE pv.name IN ['value', 'path']
OPTIONAL MATCH (pv)-[:CONTAINS]->(pe)
WITH t, m, methods, [p IN collect(DISTINCT pe.value) WHERE p IS NOT NULL] AS mp0
WITH t, m, methods, CASE WHEN size(mp0) = 0 THEN [''] ELSE mp0 END AS mpaths
OPTIONAL MATCH (t)-[:ANNOTATED_BY]->(ca)-[:OF_TYPE]->(:Type {fqn: 'org.springframework.web.bind.annotation.RequestMapping'})
OPTIONAL MATCH (ca)-[:HAS]->(cv) WHERE cv.name IN ['value', 'path']
OPTIONAL MATCH (cv)-[:CONTAINS]->(ce)
WITH m, methods, mpaths, [p IN collect(DISTINCT ce.value) WHERE p IS NOT NULL] AS cp0
WITH m, methods, mpaths, CASE WHEN size(cp0) = 0 THEN [''] ELSE cp0 END AS cpaths
UNWIND methods AS method UNWIND cpaths AS cp UNWIND mpaths AS mpath
WITH m, method, [s IN split(apoc.text.regreplace(cp + '/' + mpath, '\\{(?:[^{}]|\\{[^{}]*\\})*\\}', '{*}'), '/') WHERE s <> ''] AS segs
WITH m, method, CASE WHEN size(segs) = 0 THEN '/' ELSE reduce(s = '', seg IN segs | s + '/' + seg) END AS path
MERGE (e:Endpoint {method: method, path: path})
MERGE (m)-[:SERVES]->(e);
