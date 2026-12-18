// Sanitize: the graph keeps keys and structure, never values. Runs LAST (concepts read attribute values). Idempotent: only touches nodes that still have a value.
// Value-carrying kinds in the jQA 2.9.1 model: (:Value:Property {name,value}) from .properties; (:Xml:Attribute {name,value}); (:Xml:Text {value}) (also
//   comment/CDATA text); (:Field)-[:HAS]->(:Value:Primitive {value}) = compile-time constant. Annotation (:Value) nodes also carry `value` and are KEPT.
// Allowlist applies only inside :SpringXml documents; every other XML document loses all attribute values. The mock-FQN regex below is
//   ^[a-z][\w.]*\.[A-Z][\w$]*$ with \w spelled [A-Za-z0-9_] and \. spelled [.] (this text sits in a quoted string, avoiding double escaping).
// Every apoc.periodic.iterate call is followed by apoc.util.validate: batch errors are reported in result rows, not thrown, so without it a failed sanitize would exit 0.
// Allowlist deliberately duplicated in queries/sanitize-audit.cypher (the allowlists are the encoded spec; the audit must not import the rules it checks).
// Namespaced attributes (p:name, c:value, ...; stored under the local name with -[:OF_NAMESPACE]->) never match the allowlist.
// shortcut: annotation string values are kept (paths/locations/class refs needed by concepts); a secret in an annotation literal (e.g. @Value("${x:secret}") default) survives — add a rule if audits find any

// 1. .properties values (keep the key node).
CALL apoc.periodic.iterate(
  "MATCH (v:Value:Property) WHERE v.value IS NOT NULL RETURN v",
  "REMOVE v.value",
  {batchSize: 10000}) YIELD failedOperations, errorMessages
CALL apoc.util.validate(failedOperations > 0, 'sanitize failed: %s', [apoc.convert.toJson(errorMessages)]) RETURN 1;

// 2. Java compile-time constants on fields.
CALL apoc.periodic.iterate(
  "MATCH (:Field)-[:HAS]->(v:Value) WHERE v.value IS NOT NULL RETURN v",
  "REMOVE v.value",
  {batchSize: 10000}) YIELD failedOperations, errorMessages
CALL apoc.util.validate(failedOperations > 0, 'sanitize failed: %s', [apoc.convert.toJson(errorMessages)]) RETURN 1;

// 3. XML text / CDATA / comment content, everywhere.
CALL apoc.periodic.iterate(
  "MATCH (t:Xml) WHERE NOT t:Attribute AND t.value IS NOT NULL RETURN t",
  "REMOVE t.value",
  {batchSize: 10000}) YIELD failedOperations, errorMessages
CALL apoc.util.validate(failedOperations > 0, 'sanitize failed: %s', [apoc.convert.toJson(errorMessages)]) RETURN 1;

// 4. XML attribute values except the allowlist (SpringXml only) and the mock constructor-arg FQN.
CALL apoc.periodic.iterate(
  "MATCH (a:Xml:Attribute) WHERE a.value IS NOT NULL
   AND NOT ( EXISTS { MATCH (a)<-[:HAS_ATTRIBUTE]-(:Xml:Element)<-[:HAS_ELEMENT*0..]-(:Xml:Element)<-[:HAS_ROOT_ELEMENT]-(:SpringXml) }
     AND NOT EXISTS { MATCH (a)-[:OF_NAMESPACE]->() }
     AND ( a.name IN ['class','id','name','parent','ref','resource','base-package','location','factory-bean','factory-method','scope','abstract','lazy-init','depends-on','profile']
       OR ( a.name = 'value' AND a.value =~ '^[a-z][A-Za-z0-9_.]*[.][A-Z][A-Za-z0-9_$]*$'
            AND EXISTS { MATCH (a)<-[:HAS_ATTRIBUTE]-(:Xml:Element {name:'constructor-arg'})<-[:HAS_ELEMENT]-(:Xml:Element {name:'bean'})-[:HAS_ATTRIBUTE]->({name:'factory-method', value:'mock'}) } ) ) )
   RETURN a",
  "REMOVE a.value",
  {batchSize: 10000}) YIELD failedOperations, errorMessages
CALL apoc.util.validate(failedOperations > 0, 'sanitize failed: %s', [apoc.convert.toJson(errorMessages)]) RETURN 1;

// 5. Maven model keys copied from pom text (url/email/connection/description/...), and free-text names of developers/licenses. GAV identifiers stay.
CALL apoc.periodic.iterate(
  "MATCH (n) WHERE any(k IN ['url','email','connection','developerConnection','description','tag'] WHERE n[k] IS NOT NULL)
     OR ((n:Participant OR n:License OR n:Pom OR n:Repository OR n:Organization OR n:Role) AND n.name IS NOT NULL) RETURN n",
  "REMOVE n.url, n.email, n.connection, n.developerConnection, n.description, n.tag
   FOREACH (_ IN CASE WHEN n:Participant OR n:License OR n:Pom OR n:Repository OR n:Organization OR n:Role THEN [1] ELSE [] END | REMOVE n.name)",
  {batchSize: 10000}) YIELD failedOperations, errorMessages
CALL apoc.util.validate(failedOperations > 0, 'sanitize failed: %s', [apoc.convert.toJson(errorMessages)]) RETURN 1;
