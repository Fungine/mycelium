load helpers
setup_file() { load_fixtures; }
setup() { cd "$BATS_TEST_DIRNAME/.."; }

@test "swap serves the new run" {
  before=$(scripts/query.sh index-health | sed -n 2p | cut -d, -f1)
  scripts/build.sh --repos "$R" --out "$OUT" --store "$FXDIR/store" || true   # broken-lib is missing -> exit 3
  scripts/load.sh --in "$OUT" --repos "$R" --apps "$A"
  run scripts/swap.sh; [ "$status" -eq 0 ]
  after=$(scripts/query.sh index-health | sed -n 2p | cut -d, -f1); [ "$before" != "$after" ]
}
@test "missing dump aborts before stopping reader" {
  run scripts/swap.sh --dump /dumps/nope.dump; [ "$status" -eq 5 ]
  run cypher_reader "RETURN 1"; [ "$status" -eq 0 ]
}
@test "writer killed mid-load leaves reader and dump intact; next run is clean" {
  scripts/load.sh --in "$OUT" --repos "$R" --apps "$A" 2>"$BATS_TEST_TMPDIR/load.log" & pid=$!
  for i in $(seq 1 120); do grep -q '^\[load.sh\] scan ' "$BATS_TEST_TMPDIR/load.log" && break; sleep 1; done
  grep -q '^\[load.sh\] scan ' "$BATS_TEST_TMPDIR/load.log" || { podman kill neo4j-writer; cat "$BATS_TEST_TMPDIR/load.log"; false; }
  podman kill neo4j-writer; wait $pid || true
  run cypher_reader "RETURN 1"; [ "$status" -eq 0 ]
  run scripts/swap.sh; [ "$status" -eq 0 ]   # the previous good dump is still whole
  run scripts/load.sh --in "$OUT" --repos "$R" --apps "$A"; [ "$status" -eq 0 ]
}
@test "reader after swap still rejects writes and has no secret" {
  run scripts/swap.sh; [ "$status" -eq 0 ]
  run cypher_reader "CREATE (:Probe)"; [ "$status" -ne 0 ]
  run scripts/query.sh sanitize-audit; [ "${#lines[@]}" -le 1 ]
}
@test "failed load rolls back: reader keeps previous data, exit 6" {
  prev=$(scripts/query.sh index-health | sed -n 2p | cut -d, -f1)
  podman run --rm -v podman_dumps:/dumps --entrypoint sh docker.io/library/neo4j:5.26-community -c 'echo junk > /dumps/bad.dump'
  run scripts/swap.sh --dump /dumps/bad.dump; [ "$status" -eq 6 ]
  [ "$(scripts/query.sh index-health | sed -n 2p | cut -d, -f1)" = "$prev" ]
  run cypher_reader "CREATE (:Probe)"; [ "$status" -ne 0 ]
}
@test "--dump outside /dumps/*.dump is refused" {
  run scripts/swap.sh --dump /etc/passwd; [ "$status" -eq 5 ]
}
@test "empty READER_READONLY in the caller env cannot make the reader writable" {
  READER_READONLY= run scripts/swap.sh; [ "$status" -eq 0 ]
  run cypher_reader "CREATE (:Probe)"; [ "$status" -ne 0 ]
}
