// name: sanitize-audit
// params: none
// returns: kind, count -- nodes holding a property KEY that is not in the structural-key allowlist (kind = xml-attribute | xml-text | property | field-constant | other:<labels>:<key>); a clean graph returns no rows.
// Generic: scans every key of every node, not a re-check of 90-sanitize's rules. The allowlists are deliberately duplicated from concepts/90-sanitize.cypher (encoded spec).
// Structural keys (identifiers/metadata, classified from the live jQA 2.9.1 model): abstract artifactId basePackage byteCodeVersion characterEncodingScheme class commit cyclomaticComplexity
//   effectiveLineCount effectiveSeverity fileName final finishedAt firstLineNumber fqn group groupId id index inherited key lastLineNumber layout lineNumber location method module name optional packaging path prefix
//   repo scope severity signature sourceFileName stale startedAt standalone state static status test timestamp transient type uri valid version visibility volatile xmlVersion xmlWellFormed
//   and the Maven repository policy flags (releases*/snapshots*). `value` is allowed only for allowlisted SpringXml attributes (non-namespaced; the mock constructor-arg FQN). `name` is flagged on Maven Participant/License/Pom/Repository/Organization/Role (free text).
//   Not allowed (examples): url email connection developerConnection description tag value-on-anything-else.
// Excluded by design: annotation :Value nodes (reachable from an :Annotation via HAS/CONTAINS; class refs/paths/locations are structure, see shortcut in 90-sanitize).
MATCH (n) WHERE NOT EXISTS { MATCH (n)<-[:HAS|CONTAINS*1..3]-(:Annotation) }
UNWIND keys(n) AS k
WITH n, k WHERE (NOT k IN ['abstract','artifactId','basePackage','byteCodeVersion','characterEncodingScheme','class','commit','cyclomaticComplexity','effectiveLineCount','effectiveSeverity','fileName','final','finishedAt','firstLineNumber','fqn','group','groupId','id','index','inherited','key','lastLineNumber','layout','lineNumber','location','method','module','name','optional','packaging','path','prefix','repo','scope','severity','signature','sourceFileName','stale','startedAt','standalone','state','static','status','test','timestamp','transient','type','uri','valid','version','visibility','volatile','xmlVersion','xmlWellFormed','releasesChecksumPolicy','releasesEnabled','releasesUpdatePolicy','snapshotsChecksumPolicy','snapshotsEnabled','snapshotsUpdatePolicy']
    AND NOT ( k = 'value' AND n:Xml AND n:Attribute
      AND EXISTS { MATCH (n)<-[:HAS_ATTRIBUTE]-(:Xml:Element)<-[:HAS_ELEMENT*0..]-(:Xml:Element)<-[:HAS_ROOT_ELEMENT]-(:SpringXml) }
      AND NOT EXISTS { MATCH (n)-[:OF_NAMESPACE]->() }
      AND ( n.name IN ['class','id','name','parent','ref','resource','base-package','location','factory-bean','factory-method','scope','abstract','lazy-init','depends-on','profile']
        OR ( n.name = 'value' AND n.value =~ '^[a-z][A-Za-z0-9_.]*[.][A-Z][A-Za-z0-9_$]*$'
             AND EXISTS { MATCH (n)<-[:HAS_ATTRIBUTE]-(:Xml:Element {name:'constructor-arg'})<-[:HAS_ELEMENT]-(:Xml:Element {name:'bean'})-[:HAS_ATTRIBUTE]->({name:'factory-method', value:'mock'}) } ) ) ) )
  OR (k = 'name' AND (n:Participant OR n:License OR n:Pom OR n:Repository OR n:Organization OR n:Role))
RETURN CASE WHEN k = 'value' AND n:Xml AND n:Attribute THEN 'xml-attribute' WHEN k = 'value' AND n:Xml THEN 'xml-text' WHEN k = 'value' AND n:Property THEN 'property'
  WHEN k = 'value' AND EXISTS { MATCH (n)<-[:HAS]-(:Field) } THEN 'field-constant'
  ELSE 'other:' + reduce(s = '', l IN labels(n) | s + CASE WHEN s = '' THEN '' ELSE ':' END + l) + ':' + k END AS kind, count(*) AS count
