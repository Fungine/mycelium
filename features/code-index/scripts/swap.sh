#!/usr/bin/env bash
# Replace the reader's database with a dump, offline. swap.sh [--dump <path in dumps volume>]
# exit 0 reader serves the new graph; 4 load running; 5 dump missing/empty/not /dumps/*.dump (reader untouched)
# 6 swap failed, reader restarted on its previous data; 7 restore failed or reader not read-only: reader state unknown/stopped, manual action needed
set -euo pipefail
. "$(dirname "$0")/lib.sh"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; cd "$ROOT"
dump=/dumps/neo4j.dump
while [ $# -gt 0 ]; do case "$1" in --dump) dump="$2"; shift 2;; *) die "unknown arg $1";; esac; done

mkdir -p tmp; exec 9>tmp/load.lock
flock -n 9 || { echo "load already running"; exit 4; }
set -a; . podman/.env; set +a
export READER_READONLY=neo4j   # never inherit an empty value: that would leave the reader writable
dc() { podman compose -f podman/compose.yaml --env-file podman/.env "$@"; }
ready() { for i in $(seq 1 90); do NEO4J_USERNAME=neo4j NEO4J_PASSWORD="$READER_PASSWORD" podman exec -e NEO4J_USERNAME -e NEO4J_PASSWORD neo4j-reader cypher-shell "RETURN 1" >/dev/null 2>&1 && return 0; sleep 2; done; return 1; }

[[ "$dump" =~ ^/dumps/[A-Za-z0-9._-]+\.dump$ ]] || { log "bad --dump path: $dump"; exit 5; }
dsh 'test -s "$1"' "$dump" || { log "dump missing or empty: $dump"; exit 5; }
# neo4j-admin load takes a directory holding <db>.dump, so stage the dump under that name
dsh 'rm -rf /dumps/.in && mkdir /dumps/.in && cp "$1" /dumps/.in/neo4j.dump && chown -R neo4j:neo4j /dumps/.in' "$dump" || exit 5

keep_down=0; trap 'rc=$?; [ "$keep_down" = 1 ] || svc start neo4j-reader >&2 || true; exit $rc' EXIT   # whatever happens after the stop, bring the reader back
svc stop neo4j-reader >&2 || true
# "fresh" is decided positively: only a volume without a neo4j database may skip the backup
had_prev=0
if podman run --rm -v "${VOLP}_reader-data:/data" --entrypoint test "$NEO4J_IMG" -d /data/databases/neo4j; then
  dsh 'rm -rf /dumps/reader-prev && mkdir /dumps/reader-prev && chown neo4j:neo4j /dumps/reader-prev' \
    && adm reader-data database dump neo4j --to-path=/dumps/reader-prev >&2 \
    || { log "backup of the reader failed, not loading"; exit 6; }
  had_prev=1
else log "fresh reader volume, no backup"; fi

# load failed or reader not usable afterwards: put the previous data back
rollback() {
  log "$1"
  [ "$had_prev" = 1 ] || exit 6
  svc stop neo4j-reader >&2 || true
  adm reader-data database load neo4j --from-path=/dumps/reader-prev --overwrite-destination=true >&2 || { log "restore failed"; exit 7; }
  svc start neo4j-reader >&2 && ready || { log "reader not ready after restore"; exit 7; }
  exit 6
}
adm reader-data database load neo4j --from-path=/dumps/.in --overwrite-destination=true >&2 || rollback "load failed"
svc start neo4j-reader >&2 || rollback "reader start failed"
ready || rollback "reader not ready after load"
podman inspect neo4j-reader --format '{{range .Config.Env}}{{println .}}{{end}}' | grep -qx 'NEO4J_server_databases_read__only=neo4j' \
  || { log "reader is not read-only, stopping it"; keep_down=1; svc stop neo4j-reader >&2 || true; exit 7; }
log "swap done"
