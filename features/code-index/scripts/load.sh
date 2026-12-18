#!/usr/bin/env bash
# TRUSTED step. Holds the writer password. Only extracts tarballs and runs jQAssistant + cypher-shell: never mvn or repo code.
# load.sh --in <out-dir> --repos <index-repos.yml> --apps <applications.yml> [--keep-writer]
set -euo pipefail
. "$(dirname "$0")/lib.sh"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; cd "$ROOT"
in=; repos=; apps=; keep=0
while [ $# -gt 0 ]; do case "$1" in
  --in) in="$2"; shift 2;; --repos) repos="$2"; shift 2;; --apps) apps="$2"; shift 2;;
  --keep-writer) keep=1; shift;; *) die "unknown arg $1";; esac; done
[ -d "$in" ] && [ -f "$repos" ] && [ -f "$apps" ] || die "usage: load.sh --in <dir> --repos <file> --apps <file> [--keep-writer]"

# apps file is team-maintained input: validate shape, then pass it as ONE cypher parameter (never interpolated into cypher text)
appsjson=$(yq -o=json '.' "$apps") || die "apps file is not valid yaml"
jq -e '(.applications|type=="array") and all(.applications[]; (.name|type=="string" and length>0) and (.packaging|type=="string")
  and (.artifacts|type=="array" and length>0 and all(.[]; type=="string" and test("^[^:[:space:]]+:[^:[:space:]]+$"))))' <<<"$appsjson" >/dev/null \
  || die "malformed apps file (want applications: [{name: str, artifacts: [\"g:a\", ...], packaging: str}])"
# JSON strings/arrays are valid cypher literals; keys are fixed here so file content never becomes syntax
# lit: JSON literal with U+2028/2029/0085 escaped (a raw one splits the cypher-shell :param line and kills the load)
LIT='def lit: tojson | gsub("\u2028";"\\u2028") | gsub("\u2029";"\\u2029") | gsub("\u0085";"\\u0085");'
appslit=$(jq -r "$LIT"'"[" + ([.applications[] | "{name: \(.name|lit), artifacts: \(.artifacts|lit), packaging: \(.packaging|lit)}"] | join(", ")) + "]"' <<<"$appsjson")

started=$(date -u +%Y-%m-%dT%H:%M:%S.%3NZ)   # health timestamps are ISO-8601 UTC strings; IndexRun.id = startedAt
mkdir -p tmp; exec 9>tmp/load.lock
flock -n 9 || { echo "load already running"; exit 4; }

set -a; . podman/.env; set +a
export JQASSISTANT_STORE_REMOTE_PASSWORD="$WRITER_PASSWORD"
[ -x "${JQA_HOME:-tools/jqassistant}/bin/jqassistant" ] || scripts/fetch-tools.sh
JQA_HOME="${JQA_HOME:-$ROOT/tools/jqassistant}"
CFG="$ROOT/jqassistant/.jqassistant.yml"
dc() { podman compose -f podman/compose.yaml --env-file podman/.env --profile load "$@"; }
cy() { NEO4J_USERNAME=neo4j NEO4J_PASSWORD="$WRITER_PASSWORD" podman exec -i -e NEO4J_USERNAME -e NEO4J_PASSWORD neo4j-writer cypher-shell --format plain "$@" 2> >(grep -v oom_score_adj >&2); }
jstr() { jq -Rnr --arg v "$1" "$LIT"'$v|lit'; }

known=$(yq -r '.repos[].name' "$repos") || die "repos file is not valid yaml"   # trusted names; build output must not invent repos
svc start neo4j-writer >&2
for i in $(seq 1 90); do cy "RETURN 1" >/dev/null 2>&1 && break; [ "$i" = 90 ] && die "writer not ready"; sleep 2; done

rm -rf tmp/scan; mkdir -p tmp/scan
first=1; hstat=(); runstatus=ok; eps='[]'
for st in "$in"/*/status.json; do
  jq -e '(.repo|type=="string") and (.commit|type=="string") and (.builtAt|type=="string") and (.state|IN("fresh","stale","missing","excluded"))' "$st" >/dev/null 2>&1 || die "bad status in $st"
  name=$(jq -r .repo "$st"); state=$(jq -r .state "$st"); commit=$(jq -r .commit "$st"); builtAt=$(jq -r .builtAt "$st")
  [[ "$name" =~ ^[A-Za-z0-9._-]+$ && "$commit" =~ ^[A-Za-z0-9]*$ && "$builtAt" =~ ^[0-9T:.Z-]+$ ]] || die "bad status in $st"
  [ "$name" = "$(basename "$(dirname "$st")")" ] || die "$st: .repo '$name' does not match its directory"
  grep -qxF -- "$name" <<<"$known" || die "$st: repo '$name' is not in $repos"
  hstat+=("$name"$'\x1f'"$state"$'\x1f'"$commit"$'\x1f'"$builtAt"); [ "$state" != missing ] || runstatus=partial
  if [ "$state" = missing ]; then log "$name: missing, skipped"; continue; fi
  d="tmp/scan/$name"; mkdir -p "$d"; tar -xzf "$(dirname "$st")/build.tar.gz" -C "$d"
  # links/special files (symlink to ~/.ssh key, FIFO, /dev/zero) would be followed by jQA's file plugins
  [ -z "$(find "$d" ! -type f ! -type d -print -quit)" ] || die "$name: tarball contains links or special files"
  # endpoints.json (angular, from the untrusted build step): validate strictly, tag with the repo, pass later as ONE cypher parameter
  if [ -f "$d/endpoints.json" ]; then
    jq -e 'type=="array" and all(.[]; (.file|type=="string" and length>0 and (startswith("/")|not) and (test("(^|/)\\.\\.(/|$)")|not))
      and (.line|type=="number" and . >= 0 and floor==.) and (.method|IN("GET","POST","PUT","DELETE","PATCH")) and (.path|type=="string" and startswith("/")))' "$d/endpoints.json" >/dev/null 2>&1 \
      || die "$name: malformed endpoints.json (want [{file: rel path, line: int, method: GET|POST|PUT|DELETE|PATCH, path: \"/...\"}])"
    eps=$(jq -c --arg r "$name" --argjson acc "$eps" '$acc + [.[] | {repo:$r, file, line, method, path}]' "$d/endpoints.json")
  fi
  # resources/ and test-resources/ duplicate files already inside classes/ and test-classes/ (XML/properties are scanned there)
  # every module (build.sh stages each at <rel>/pom.xml, <rel>/classes, <rel>/test-classes)
  files=(); while IFS= read -r -d '' pm; do
    rel=${pm#"$ROOT/$d"}; [[ "$rel" != *,* && "$rel" != *..* ]] || die "$name: module path '$rel' contains ',' or '..'"  # -f list is comma-joined
    for p in "java:classpath::$(dirname "$pm")/classes" "java:classpath::$(dirname "$pm")/test-classes" "$pm"; do
    [ -e "${p##*::}" ] && files+=("$p"); done; done < <(find "$ROOT/$d" -name pom.xml -not -path '*/classes/*' -not -path '*/test-classes/*' -not -path '*/resources/*' -not -path '*/test-resources/*' -print0 | sort -z)
  [ ${#files[@]} -gt 0 ] || { log "$name: nothing to scan"; continue; }
  log "scan $name ($state) reset=$([ $first = 1 ] && echo true || echo false)"
  jqa scan -C "$CFG" -Djqassistant.scan.reset=$([ $first = 1 ] && echo true || echo false) -f "$(IFS=,; echo "${files[*]}")" >tmp/jqa-scan.log 2>&1 \
    || { tail -30 tmp/jqa-scan.log >&2; die "jqa scan failed for $name"; }
  first=0
  cy -P "{repo: $(jstr "$name")}" -P "{commit: $(jstr "$commit")}" -P "{state: $(jstr "$state")}" <jqassistant/tag.cypher >/dev/null \
    || die "tagging failed for $name"
done
[ $first = 0 ] || die "no repo scanned"

log "resolve classpath"
jqa analyze -C "$CFG" -Djqassistant.analyze.concepts=java-classpath:Resolve >tmp/jqa-analyze.log 2>&1 \
  || { tail -30 tmp/jqa-analyze.log >&2; die "java-classpath:Resolve failed"; }
# fixed keys again: file content never becomes cypher syntax
epslit=$(jq -r "$LIT"'"[" + ([.[] | "{repo: \(.repo|lit), file: \(.file|lit), line: \(.line), method: \(.method|lit), path: \(.path|lit)}"] | join(", ")) + "]"' <<<"$eps")
for f in concepts/[0-9][0-9]-*.cypher; do
  [ -e "$f" ] || break
  # big JSON params go through stdin (:param), not argv (128 KiB per-argument cap)
  log "concept $f"; { printf ':param apps => %s;\n:param endpoints => %s;\n' "$appslit" "$epslit"; cat "$f"; } | cy >/dev/null || die "concept $f failed"
done
# seeds that match no scanned pom: warn, don't die (version-agnostic g:a match, same as 45-applications)
while IFS= read -r l; do [ -z "$l" ] || log "WARNING: applications seed matches no scanned artifact: $l"; done < <(
  { printf ':param apps => %s;\n' "$appslit"; echo 'UNWIND $apps AS app UNWIND app.artifacts AS ga WITH app, ga WHERE NOT EXISTS { MATCH (:Pom {groupId: split(ga, ":")[0], artifactId: split(ga, ":")[1]}) } RETURN app.name + " -> " + ga'; } | cy | tail -n +2 | tr -d '"')
# index health, written before the gate so the audit covers it. Every value is a cypher-shell parameter (status.json is untrusted).
log "index health ($runstatus)"
cy -P "{id: $(jstr "$started")}" -P "{startedAt: $(jstr "$started")}" -P "{finishedAt: $(jstr "$(date -u +%Y-%m-%dT%H:%M:%S.%3NZ)")}" -P "{status: $(jstr "$runstatus")}" \
  <<<'MERGE (r:IndexRun {id: $id}) SET r.startedAt = $startedAt, r.finishedAt = $finishedAt, r.status = $status;' >/dev/null || die "health run write failed"
for row in "${hstat[@]}"; do
  IFS=$'\x1f' read -r hn hs hc hb <<<"$row"
  cy -P "{id: $(jstr "$started")}" -P "{name: $(jstr "$hn")}" -P "{state: $(jstr "$hs")}" -P "{commit: $(jstr "$hc")}" -P "{builtAt: $(jstr "$hb")}" \
    <<<'MATCH (r:IndexRun {id: $id}) MERGE (p:Repo {name: $name}) CREATE (r)-[:SCANNED {state: $state, commit: $commit, builtAt: $builtAt}]->(p);' >/dev/null || die "health write failed for $hn"
done
scripts/sanitize-gate.sh || die "sanitize-audit failed"

if [ "$keep" != 1 ]; then
  # offline dump, only after the gate passed; temp dir + rename so a killed load never leaves a half-written neo4j.dump
  svc stop neo4j-writer >&2
  dsh 'rm -rf /dumps/.tmp && mkdir /dumps/.tmp && chown neo4j:neo4j /dumps/.tmp' || die "dump prep failed"
  adm writer-data database dump neo4j --to-path=/dumps/.tmp >&2 || die "neo4j-admin dump failed"
  dsh 'mv /dumps/.tmp/neo4j.dump /dumps/neo4j.dump && rmdir /dumps/.tmp' || die "dump rename failed"
fi
log "load done"
