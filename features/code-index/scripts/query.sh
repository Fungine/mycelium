#!/usr/bin/env bash
# query.sh [--target reader|writer] <name> [key=value ...] -> plain cypher-shell output (header row first)
set -euo pipefail
. "$(dirname "$0")/lib.sh"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
set -a; . "$ROOT/podman/.env"; set +a
target=reader
[ "${1:-}" = "--target" ] && { target="${2:?}"; shift 2; }
case "$target" in reader) c=neo4j-reader; pw=$READER_PASSWORD;; writer) c=neo4j-writer; pw=$WRITER_PASSWORD;; *) die "bad target $target";; esac
name="${1:?usage: query.sh [--target reader|writer] <name> [key=value ...]}"; shift
f="$ROOT/queries/$name.cypher"; [ -f "$f" ] || die "no such query: $name"
args=()
for kv in "$@"; do
  k="${kv%%=*}"; [[ "$kv" == *=* && "$k" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]] || die "bad param $kv"
  args+=(-P "{$k: $(jq -Rn --arg v "${kv#*=}" '$v')}")   # JSON string literal is a valid Cypher string (handles $, quotes)
done
# password via env (podman exec -e NAME copies from our env), never on the command line
NEO4J_USERNAME=neo4j NEO4J_PASSWORD="$pw" podman exec -i -e NEO4J_USERNAME -e NEO4J_PASSWORD "$c" cypher-shell --format plain "${args[@]}" <"$f" 2> >(grep -v oom_score_adj >&2)
