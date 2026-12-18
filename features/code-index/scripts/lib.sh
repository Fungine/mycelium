# Shared shell helpers. Source me; never reads secrets.
log() { echo "[$(basename "$0")] $*" >&2; }
die() { log "ERROR: $*"; exit 1; }
# yq_repos <file>: one TSV line per repo: name url kind restricted
yq_repos() { yq -r '.repos[] | [.name, .url, .kind, (.restricted // false)] | @tsv' "$1"; }
# jqa <args>: jQAssistant CLI from JQA_HOME (default tools/jqassistant, see fetch-tools.sh)
jqa() { "${JQA_HOME:-$(dirname "${BASH_SOURCE[0]}")/../tools/jqassistant}/bin/jqassistant" "$@"; }
# One-off containers on the compose volumes (project name = dir name "podman"); the image entrypoint runs neo4j-admin as the neo4j user.
NEO4J_IMG=docker.io/library/neo4j:5.26-community; VOLP="${COMPOSE_PROJECT_NAME:-podman}"
# adm <data-volume> <neo4j-admin args...>
adm() { local v="$1"; shift; podman run --rm -v "${VOLP}_$v:/data" -v "${VOLP}_dumps:/dumps" "$NEO4J_IMG" neo4j-admin "$@" 2> >(grep -v oom_score_adj >&2); }
# dsh '<sh script using $1..>' [args]: root shell on the dumps volume
dsh() { local s="$1"; shift; podman run --rm -v "${VOLP}_dumps:/dumps" --entrypoint sh "$NEO4J_IMG" -c "$s" _ "$@" 2> >(grep -v oom_score_adj >&2); }
# svc start|stop <service>: INDEX_RUNTIME=compose (default, needs the caller's dc) or quadlet (systemd user unit, untested off the team VM).
svc() {
  case "${INDEX_RUNTIME:-compose}:$1" in
    compose:start) dc up -d "$2";; compose:stop) dc stop "$2";;
    quadlet:start|quadlet:stop) systemctl --user "$1" "$2.service";;
    *) die "svc: bad INDEX_RUNTIME/action ${INDEX_RUNTIME:-compose}:$1";;
  esac
}
