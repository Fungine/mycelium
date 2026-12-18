load helpers
setup_file() { load_fixtures; }
# the stale test reloads the writer with a different graph; restore the shared fixture graph for later files
teardown_file() { rm -f "$FXDIR/loaded"; load_fixtures; }
setup() { cd "$BATS_TEST_DIRNAME/.."; }

@test "index-health: fresh and missing repos, run is partial" {
  run scripts/query.sh index-health
  [ "$status" -eq 0 ]; rows=$(csv_rows "$output")
  [[ "$rows" == *"util-notify,fresh,"* ]]; [[ "$rows" == *"trading-app,fresh,"* ]]; [[ "$rows" == *"broken-lib,missing,,"* ]]
  run cypher_reader "MATCH (r:IndexRun) RETURN r.status"; [[ "$output" == *"partial"* ]]
}

@test "stale repo is reported stale and its artifacts carry stale=true" {
  S="$BATS_TEST_TMPDIR"; g=$(fixture_git util-notify)
  printf 'repos:\n  - {name: util-notify, url: "%s", kind: util, restricted: false, deployment: false}\n' "$g" > "$S/repos.yml"
  scripts/build.sh --repos "$S/repos.yml" --out "$S/out0" --store "$S/store" --only util-notify
  echo 'class Broken {' > "$g/src/main/java/Broken.java"
  git -C "$g" add -A; git -C "$g" -c user.name=f -c user.email=f@example.invalid commit -q -m break
  scripts/build.sh --repos "$S/repos.yml" --out "$S/out" --store "$S/store" --only util-notify
  [ "$(jq -r .state "$S/out/util-notify/status.json")" = stale ]
  scripts/load.sh --in "$S/out" --repos "$S/repos.yml" --apps "$A" --keep-writer
  run scripts/query.sh --target writer index-health; rows=$(csv_rows "$output")
  [[ "$rows" == *"util-notify,stale,"* ]]
  run cypher_writer "MATCH (a:Artifact {repo:'util-notify'}) RETURN DISTINCT a.stale"; [[ "$output" == *"TRUE"* ]]
  run cypher_writer "MATCH (r:IndexRun) RETURN r.status"; [[ "$output" == *"ok"* ]]
}

@test "malformed status.json makes load die" {
  S="$BATS_TEST_TMPDIR"; mkdir -p "$S/out/x"; echo '{"repo":"x","state":"bogus","commit":"","builtAt":"t"}' > "$S/out/x/status.json"
  run scripts/load.sh --in "$S/out" --repos "$R" --apps "$A" --keep-writer
  [ "$status" -ne 0 ]; [[ "$output" == *"bad status"* ]]
}
