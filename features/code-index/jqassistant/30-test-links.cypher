// Test links. Idempotent (MERGE/SET only). Run by load.sh after 20-spring-xml.cypher.
// Produces: (:Test)-[:TESTS_OR_MOCKS]->(:Type); (:SpringXml {test:true})-[:MOCKS]->(:Type);
//   (:Test)-[:CONFIGURED_BY]->(:SpringXml) (extra: @ContextConfiguration locations -> XML);
//   (:Test)-[:CONTEXT_MAY_LOAD {via:'xml-context'|'scan', distance}]->(:Type).
// jQA annotation model: (t)-[:ANNOTATED_BY]->(a)-[:OF_TYPE]->(at); (a)-[:HAS]->(v:Value {name}); array values: (v)-[:CONTAINS]->(e {name:'[0]', value}),
//   class values: (e)-[:IS]->(:Type); single strings are also arrays. @ContextConfiguration is read from the test type or any superclass (EXTENDS*0..5, @Inherited); stereotypes are matched on direct annotations only.
// Shortcuts: location match is by path suffix (relative locations are not resolved against the test package); @Import/@ImportResource and
//   basePackageClasses are ignored; meta-annotated stereotypes (custom composed annotations) are not recognised.

// 1. Test -> type in another scanned (repo-tagged) artifact: certain link.
MATCH (ta:Artifact)-[:CONTAINS]->(t:Test)-[:DEPENDS_ON]->(x:Type)<-[:CONTAINS]-(oa:Artifact)
WHERE oa <> ta AND oa.repo IS NOT NULL AND NOT x:Test
MERGE (t)-[:TESTS_OR_MOCKS]->(x);

// 2. XML mocks: constructor-arg value (FQN; the load step keeps only FQN-shaped values) under a factory-method="mock" bean.
MATCH (d:SpringXml {test: true})-[:HAS_ROOT_ELEMENT]->(:Xml:Element)-[:HAS_ELEMENT*]->(b:Xml:Element {name:'bean'})-[:HAS_ATTRIBUTE]->({name:'factory-method', value:'mock'})
MATCH (b)-[:HAS_ELEMENT]->(:Xml:Element {name:'constructor-arg'})-[:HAS_ATTRIBUTE]->(v {name:'value'})
WHERE v.value =~ '^[a-z][\\w.]*\\.[A-Z][\\w$]*$'
MATCH (x:Type {fqn: v.value}) WHERE NOT (x)-[:RESOLVES_TO]->()
MERGE (d)-[:MOCKS]->(x);

// 3. @ContextConfiguration(locations|value) -> SpringXml by classpath path suffix.
MATCH (t:Test)-[:EXTENDS*0..5]->(:Type)-[:ANNOTATED_BY]->(a)-[:OF_TYPE]->(:Type {fqn:'org.springframework.test.context.ContextConfiguration'})
MATCH (a)-[:HAS]->(v) WHERE v.name IN ['locations', 'value']
OPTIONAL MATCH (v)-[:CONTAINS]->(e)
WITH DISTINCT t, coalesce(e.value, v.value) AS loc WHERE loc IS NOT NULL
WITH t, replace(replace(replace(loc, 'classpath*:', ''), 'classpath:', ''), 'file:', '') AS raw
WITH t, CASE WHEN raw STARTS WITH '/' THEN raw ELSE '/' + raw END AS suffix
MATCH (x:SpringXml) WHERE x.path ENDS WITH suffix
MERGE (t)-[:CONFIGURED_BY]->(x);

// 4. xml-context: beans defined in the configured XML or anything it imports; distance = IMPORTS hops.
MATCH (t:Test)-[:CONFIGURED_BY]->(x0:SpringXml)
MATCH p = (x0)-[:IMPORTS*0..10]->(:SpringXml)-[:DEFINES]->(:SpringBean)-[:OF_TYPE]->(ty:Type)
WITH t, ty, min(length(p) - 2) AS dist
MERGE (t)-[r:CONTEXT_MAY_LOAD {via: 'xml-context'}]->(ty) SET r.distance = dist;

// 5. scan declared in a reachable XML: stereotype types under the base package; distance = IMPORTS hops to that XML.
MATCH (t:Test)-[:CONFIGURED_BY]->(x0:SpringXml)
MATCH p = (x0)-[:IMPORTS*0..10]->(x:SpringXml)-[s:SCANS]->(:Package)
WITH t, s.basePackage AS bp, min(length(p) - 1) AS dist
MATCH (ty:Type)-[:ANNOTATED_BY]->()-[:OF_TYPE]->(st:Type)
WHERE st.fqn IN ['org.springframework.stereotype.Component', 'org.springframework.stereotype.Service', 'org.springframework.stereotype.Repository',
                 'org.springframework.stereotype.Controller', 'org.springframework.web.bind.annotation.RestController',
                 'org.springframework.context.annotation.Configuration']
  AND ty.fqn STARTS WITH bp + '.' AND NOT ty:Test AND EXISTS { MATCH (a:Artifact)-[:CONTAINS]->(ty) WHERE a.repo IS NOT NULL }
WITH t, ty, min(dist) AS dist
MERGE (t)-[r:CONTEXT_MAY_LOAD {via: 'scan'}]->(ty) SET r.distance = dist;

// 6. scan via @ContextConfiguration(classes=C) where C has @ComponentScan(value|basePackages) or @SpringBootApplication (scanBasePackages, else own package).
MATCH (t:Test)-[:EXTENDS*0..5]->(:Type)-[:ANNOTATED_BY]->(a)-[:OF_TYPE]->(:Type {fqn:'org.springframework.test.context.ContextConfiguration'})
MATCH (a)-[:HAS]->({name: 'classes'})-[:CONTAINS]->()-[:IS]->(c:Type)
MATCH (c)-[:ANNOTATED_BY]->(ca)-[:OF_TYPE]->(cat:Type)
WHERE cat.fqn IN ['org.springframework.context.annotation.ComponentScan', 'org.springframework.boot.autoconfigure.SpringBootApplication']
OPTIONAL MATCH (ca)-[:HAS]->(pv) WHERE pv.name IN ['value', 'basePackages', 'scanBasePackages']
OPTIONAL MATCH (pv)-[:CONTAINS]->(pe)
WITH t, c, collect(DISTINCT coalesce(pe.value, pv.value)) AS declared
WITH t, [p IN declared WHERE p IS NOT NULL] AS pkgs, c
WITH t, CASE WHEN size(pkgs) > 0 THEN pkgs
             ELSE [substring(c.fqn, 0, size(c.fqn) - size(split(c.fqn, '.')[-1]) - 1)] END AS pkgs
UNWIND pkgs AS bp
MATCH (ty:Type)-[:ANNOTATED_BY]->()-[:OF_TYPE]->(st:Type)
WHERE st.fqn IN ['org.springframework.stereotype.Component', 'org.springframework.stereotype.Service', 'org.springframework.stereotype.Repository',
                 'org.springframework.stereotype.Controller', 'org.springframework.web.bind.annotation.RestController',
                 'org.springframework.context.annotation.Configuration']
  AND ty.fqn STARTS WITH bp + '.' AND NOT ty:Test AND EXISTS { MATCH (a:Artifact)-[:CONTAINS]->(ty) WHERE a.repo IS NOT NULL }
WITH DISTINCT t, ty
MERGE (t)-[r:CONTEXT_MAY_LOAD {via: 'scan'}]->(ty) SET r.distance = 0;
