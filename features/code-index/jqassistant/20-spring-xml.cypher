// Spring XML concepts (main + test contexts). Idempotent (MERGE/SET only). Run by load.sh after java-classpath:Resolve.
// jQA XML model (verified in 2.9.1 graph):
//  - (Artifact:Directory)-[:CONTAINS]->(d:File:Document:Xml {fileName:'/x.xml'}); repo/commit/state/stale tagged by tag.cypher on d.
//    Test XML lives in the artifact with test=true (module 'test-classes'); resources are copies inside classes/ and test-classes/.
//  - (d)-[:HAS_ROOT_ELEMENT]->(e:Xml:Element {name, lineNumber}); name is the local name (no prefix; uri/prefix are NOT on the element).
//  - Prefixed elements have (e)-[:OF_NAMESPACE]->(:Xml:Namespace {uri, prefix}); unprefixed (default-ns) elements have NONE, so the root's namespace is read
//    from (root)-[:DECLARES_NAMESPACE]->(Namespace {uri}). Same relationships: (e)-[:HAS_ELEMENT]->(child element) (also HAS_FIRST_CHILD/HAS_LAST_CHILD/HAS_SIBLING).
//  - (e)-[:HAS_ATTRIBUTE]->(:Xml:Attribute {name, value}); attribute names are unprefixed local names.
//  - Package nodes exist once per artifact (same fqn can occur several times) -> SCANS links all packages with that fqn.
// Shortcuts: relative imports are not normalised for '..'; wildcard->regex escapes regex metachars, '?', '*', '**'; '${' locations are unresolved.

// 1. Classify: root <beans> in the Spring beans namespace. path/test derive from the file name and containing artifact.
MATCH (a:Artifact)-[:CONTAINS]->(d:Xml:Document)-[:HAS_ROOT_ELEMENT]->(:Xml:Element {name:'beans'})-[:DECLARES_NAMESPACE]->(:Xml:Namespace {uri:'http://www.springframework.org/schema/beans'})
SET d:SpringXml, d.path = d.fileName, d.test = coalesce(a.test, false);

// 2. Beans (any depth) and their types by FQN (resolved placeholders excluded).
MATCH (d:SpringXml)-[:HAS_ROOT_ELEMENT]->(:Xml:Element)-[:HAS_ELEMENT*]->(b:Xml:Element {name:'bean'})
WITH d, b,
  [(b)-[:HAS_ATTRIBUTE]->(x {name:'id'}) WHERE NOT (x)-[:OF_NAMESPACE]->() | x.value][0] AS id,
  [(b)-[:HAS_ATTRIBUTE]->(x {name:'name'}) WHERE NOT (x)-[:OF_NAMESPACE]->() | x.value][0] AS name,
  [(b)-[:HAS_ATTRIBUTE]->(x {name:'class'}) WHERE NOT (x)-[:OF_NAMESPACE]->() | x.value][0] AS cls
MERGE (s:SpringBean {key: d.repo + '|' + toString(d.test) + '|' + d.path + '|' + toString(b.lineNumber) + '|' + coalesce(cls, '')})
SET s.id = id, s.name = name, s.class = cls
MERGE (d)-[:DEFINES]->(s)
WITH s, cls WHERE cls IS NOT NULL
MATCH (t:Type {fqn: cls}) WHERE NOT (t)-[:RESOLVES_TO]->()
MERGE (s)-[:OF_TYPE]->(t);

// 3. Component scans: comma/whitespace-separated base-package, placeholders stay as text (no Package match).
MATCH (d:SpringXml)-[:HAS_ROOT_ELEMENT]->(:Xml:Element)-[:HAS_ELEMENT*]->(e:Xml:Element {name:'component-scan'})-[:OF_NAMESPACE]->(:Xml:Namespace {uri:'http://www.springframework.org/schema/context'})
MATCH (e)-[:HAS_ATTRIBUTE]->(x0 {name:'base-package'}) WHERE NOT (x0)-[:OF_NAMESPACE]->()
WITH d, e, [(e)-[:HAS_ATTRIBUTE]->(x {name:'base-package'}) WHERE NOT (x)-[:OF_NAMESPACE]->() | x.value][0] AS bp
UNWIND [p IN split(replace(replace(replace(replace(bp, ' ', ','), '\n', ','), ';', ','), '\t', ','), ',') WHERE p <> ''] AS pkg
OPTIONAL MATCH (p:Package {fqn: pkg})
WITH d, pkg, collect(p) AS ps
FOREACH (p IN ps | MERGE (d)-[:SCANS {basePackage: pkg}]->(p))
FOREACH (_ IN CASE WHEN size(ps) = 0 THEN [1] ELSE [] END |
  MERGE (u:UnresolvedScan {basePackage: pkg}) MERGE (d)-[:SCANS_UNRESOLVED]->(u));

// 4. Imports. classpath[*]: -> any SpringXml (any repo) whose path ends with /x.xml; relative -> same artifact, importing file's dir.
MATCH (d:SpringXml)-[:HAS_ROOT_ELEMENT]->(:Xml:Element)-[:HAS_ELEMENT*]->(i:Xml:Element {name:'import'})-[:HAS_ATTRIBUTE]->(x0 {name:'resource'}) WHERE NOT (x0)-[:OF_NAMESPACE]->()
WITH d, [(i)-[:HAS_ATTRIBUTE]->(x {name:'resource'}) WHERE NOT (x)-[:OF_NAMESPACE]->() | x.value][0] AS loc
WITH d, loc,
  CASE WHEN loc STARTS WITH 'classpath*:' THEN substring(loc, 11)
       WHEN loc STARTS WITH 'classpath:' THEN substring(loc, 10)
       WHEN loc CONTAINS ':' THEN null ELSE loc END AS raw0,
  loc STARTS WITH 'classpath' AS cp
WITH d, loc, cp, CASE WHEN raw0 CONTAINS '${' THEN null ELSE raw0 END AS raw  // placeholders stay unresolved
WITH d, loc, cp,
  CASE WHEN raw IS NULL THEN null ELSE
    replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(CASE WHEN raw STARTS WITH '/' THEN raw ELSE '/' + raw END,'\\','\\\\'),'(','\\('),')','\\)'),'[','\\['),']','\\]'),'{','\\{'),'}','\\}'),'+','\\+'),'^','\\^'),'$','\\$'), '.', '\\.'), '?', '[^/]'), '**', '§'), '*', '[^/]*'), '§', '.*') END AS rx,
  CASE WHEN raw IS NULL THEN null ELSE
    CASE WHEN cp THEN '.*' ELSE '' END END AS pre,
  CASE WHEN raw IS NULL OR cp THEN '' ELSE
    replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(replace(substring(d.path, 0, size(d.path) - size(split(d.path, '/')[-1])),'\\','\\\\'),'(','\\('),')','\\)'),'[','\\['),']','\\]'),'{','\\{'),'}','\\}'),'+','\\+'),'^','\\^'),'$','\\$'), '.', '\\.') END AS dir
OPTIONAL MATCH (t:SpringXml)
  WHERE rx IS NOT NULL AND t.path =~ (CASE WHEN cp THEN '.*' + rx ELSE dir + substring(rx, 1) END)
    AND (cp OR EXISTS { MATCH (a:Artifact)-[:CONTAINS]->(d) MATCH (a)-[:CONTAINS]->(t) })
WITH d, loc, collect(DISTINCT t) AS ts
FOREACH (t IN ts | MERGE (d)-[r:IMPORTS {location: loc}]->(t))
FOREACH (_ IN CASE WHEN size(ts) = 0 THEN [1] ELSE [] END |
  MERGE (u:UnresolvedImport {location: loc}) MERGE (d)-[:IMPORTS_UNRESOLVED]->(u));
