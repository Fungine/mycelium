#!/usr/bin/env bash
# Untrusted build step: runs repo code (mvn). Must never read podman/.env or Neo4j credentials.
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

repos= out= store= only=
while [ $# -gt 0 ]; do
  case "$1" in
    --repos) repos=$2; shift 2;; --out) out=$2; shift 2;;
    --store) store=$2; shift 2;; --only) only=$2; shift 2;;
    *) die "unknown arg $1";;
  esac
done
[ -f "$repos" ] && [ -n "$out" ] && [ -n "$store" ] || die "usage: build.sh --repos F --out D --store D [--only NAME]"
mkdir -p "$out" "$store"
out=$(realpath "$out"); store=$(realpath "$store")
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT

# stage_tar <clone> <kind> <tarball>: copy build outputs per module into a stage dir and tar it.
stage_tar() {
  local clone=$1 kind=$2 tarball=$3 stage pom d r pre
  stage=$(mktemp -d -p "$work")
  while IFS= read -r -d '' pom; do
    d=$(dirname "$pom"); r=${d#"$clone"}; r=${r#/}; pre=${r:+$r/}
    mkdir -p "$stage/$pre"
    cp "$pom" "$stage/${pre}pom.xml"
    [ -d "$d/target/classes" ] && cp -r "$d/target/classes" "$stage/${pre}classes"
    [ -d "$d/target/test-classes" ] && cp -r "$d/target/test-classes" "$stage/${pre}test-classes"
  done < <(find "$clone" -name pom.xml -not -path '*/target/*' -not -path '*/.git/*' -print0)
  if [ "$kind" = angular ] && [ -d "$clone/src" ]; then
    cp -r "$clone/src" "$stage/src"
    "$(dirname "${BASH_SOURCE[0]}")/extract-ts-endpoints.sh" "$clone" >"$stage/endpoints.json" || return 1
  fi
  find "$stage" -type l -delete   # build code can plant symlinks under target/; load.sh rejects any link
  tar_dir "$stage" "$tarball"
}
# tar_dir <dir> <tarball>: tar the top-level entries of dir (empty dir gives an empty archive).
tar_dir() { find "$1" -mindepth 1 -maxdepth 1 -printf '%P\0' | tar -czf "$2" -C "$1" --null -T -; }

write_status() { # name state commit builtAt file
  jq -n --arg r "$1" --arg s "$2" --arg c "$3" --arg b "$4" '{repo:$r,state:$s,commit:$c,builtAt:$b}' > "$5"; }

# build_one <name> <url> <kind> <restricted>: returns non-zero on any failure (caller handles).
build_one() {
  local name=$1 url=$2 kind=$3 restricted=$4 o=$out/$1 clone=$work/$1 commit f
  [ -d "$url" ] && url="file://$(realpath "$url")"
  local src=${url#file://}
  if [ -d "$src" ] && [ ! -e "$src/.git" ] && [ -f "$src/.index-commit" ]; then
    # pre-cloned source from the CI clone job: no .git shipped, commit recorded next to the tree
    cp -r "$src" "$clone" || return 1
    commit=$(tr -d '[:space:]' < "$clone/.index-commit"); rm -f "$clone/.index-commit"
    [[ "$commit" =~ ^[0-9a-f]{7,64}$ ]] || return 1
  else
    git clone -q --depth 1 "$url" "$clone" || return 1
    commit=$(git -C "$clone" rev-parse HEAD) || return 1
    rm -rf "$clone/.git"
  fi
  local rc=0
  gitleaks detect --no-git -s "$clone" -r "$o/gitleaks.json" -f json --redact >/dev/null 2>&1 || rc=$?
  [ "$rc" -le 1 ] && [ -s "$o/gitleaks.json" ] || return 1
  jq -j '.[] | .File + "\u0000"' "$o/gitleaks.json" | xargs -0 -r rm -f --
  if [ "$restricted" = true ]; then
    local s; s=$(mktemp -d -p "$work"); { [ -f "$clone/pom.xml" ] && [ ! -L "$clone/pom.xml" ] && cp "$clone/pom.xml" "$s/"; } || true
    tar_dir "$s" "$o/build.tar.gz"
    write_status "$name" excluded "$commit" "$(date -u +%FT%TZ)" "$o/status.json"
    return 0
  fi
  # angular repos have no pom; everything else must build
  if [ -f "$clone/pom.xml" ]; then
    (cd "$clone" && mvn -B -q -DskipTests install >"$work/$name.mvn.log" 2>&1) \
      || { tail -n 20 "$work/$name.mvn.log" >&2; return 1; }
  fi
  stage_tar "$clone" "$kind" "$o/build.tar.gz" || return 1
  write_status "$name" fresh "$commit" "$(date -u +%FT%TZ)" "$o/status.json"
  cp "$o/build.tar.gz" "$store/$name.tar.gz"; cp "$o/status.json" "$store/$name.status.json"
}

missing=0
while IFS=$'\t' read -r name url kind restricted; do
  [ -z "$only" ] || [ "$only" = "$name" ] || continue
  rm -rf "$out/$name"; mkdir -p "$out/$name"
  if build_one "$name" "$url" "$kind" "$restricted"; then
    log "$name: $(jq -r .state "$out/$name/status.json")"; continue
  fi
  [ -s "$out/$name/gitleaks.json" ] || echo '[]' > "$out/$name/gitleaks.json"
  if [ "$restricted" != true ] && [ -f "$store/$name.tar.gz" ] && [ -f "$store/$name.status.json" ]; then
    cp "$store/$name.tar.gz" "$out/$name/build.tar.gz"
    jq '.state="stale"' "$store/$name.status.json" > "$out/$name/status.json"
  else
    write_status "$name" missing "" "$(date -u +%FT%TZ)" "$out/$name/status.json"; missing=1
  fi
  log "$name: $(jq -r .state "$out/$name/status.json")"
done < <(yq_repos "$repos")
[ "$missing" -eq 0 ] || exit 3
