# Shared bats helpers. Sources secrets from podman/.env.
_here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
set -a; . "$_here/../podman/.env"; set +a

cypher_reader() { NEO4J_USERNAME=neo4j NEO4J_PASSWORD="$READER_PASSWORD" podman exec -e NEO4J_USERNAME -e NEO4J_PASSWORD neo4j-reader cypher-shell --format plain "$1"; }
cypher_writer() { NEO4J_USERNAME=neo4j NEO4J_PASSWORD="$WRITER_PASSWORD" podman exec -e NEO4J_USERNAME -e NEO4J_PASSWORD neo4j-writer cypher-shell --format plain "$1"; }

# Poll until the reader answers (first start downloads APOC; can take a minute+).
wait_for_reader() {
  local i
  for i in $(seq 1 "${WAIT_TRIES:-90}"); do
    cypher_reader "RETURN 1" >/dev/null 2>&1 && return 0
    sleep 2
  done
  echo "reader not ready" >&2; return 1
}

# fixture_git <name>: copy fixtures/repos/<name> to $BATS_TMPDIR/git/<name>, git init + commit, echo path.
fixture_git() {
  local dst="$BATS_TMPDIR/git/$1"
  rm -rf "$dst"; mkdir -p "$BATS_TMPDIR/git"
  cp -r "$_here/../fixtures/repos/$1" "$dst"
  find "$dst" -name target -type d -prune -exec rm -rf {} +
  git -C "$dst" init -q
  git -C "$dst" add -A
  git -C "$dst" -c user.name=fixture -c user.email=fixture@example.invalid commit -q -m "fixture $1"
  echo "$dst"
}

# load_fixtures: call from setup_file. Builds all fixture repos and loads them (dump) and swaps them into the reader once per bats run
# (cached under $BATS_RUN_TMPDIR/fx, so later files reuse it). Exports FXDIR, OUT, R, A.
load_fixtures() {
  export FXDIR="$BATS_RUN_TMPDIR/fx" A="$_here/../fixtures/applications.fixture.yml"
  export OUT="$FXDIR/out" R="$FXDIR/repos.yml"
  [ -f "$FXDIR/loaded" ] && return 0
  mkdir -p "$FXDIR"; echo "repos:" > "$R"
  local n k
  for n in util-base util-notify trading-app portal-ui broken-lib; do
    k=util; [ $n = trading-app ] && k=app; [ $n = portal-ui ] && k=angular
    printf '  - {name: %s, url: "%s", kind: %s, restricted: false, deployment: false}\n' "$n" "$(fixture_git $n)" $k >> "$R"
  done
  "$_here/../scripts/build.sh" --repos "$R" --out "$OUT" --store "$FXDIR/store" || true   # broken-lib is missing -> exit 3
  "$_here/../scripts/load.sh" --in "$OUT" --repos "$R" --apps "$A"
  "$_here/../scripts/swap.sh"
  touch "$FXDIR/loaded"
}

# ensure_writer: start the (load-profile) writer on its existing data volume and wait for bolt. For tests that inspect or mutate the writer.
ensure_writer() {
  podman compose -f "$_here/../podman/compose.yaml" --env-file "$_here/../podman/.env" --profile load up -d neo4j-writer >&2 || return 1
  local i
  for i in $(seq 1 90); do cypher_writer "RETURN 1" >/dev/null 2>&1 && return 0; sleep 2; done
  echo "writer not ready" >&2; return 1
}

# csv_rows: strip cypher-shell plain-output quotes and ", " separators so rows read repo,testClass,link,via,distance.
csv_rows() { printf '%s\n' "$1" | sed -e 's/"//g' -e 's/, /,/g'; }

# install_util_base: util-notify depends on util-base-core; install it into ~/.m2 before building util-notify on its own.
install_util_base() { mvn -B -q -f "$_here/../fixtures/repos/util-base/pom.xml" -DskipTests install; }
