bats_require_minimum_version 1.5.0
load helpers
setup_file() { load_fixtures; }
setup() { cd "$BATS_TEST_DIRNAME/.."; }

@test "extractor finds the portal-ui calls" {
  run --separate-stderr scripts/extract-ts-endpoints.sh fixtures/repos/portal-ui
  [ "$(jq -r '.[] | .method + " " + .path' <<<"$output")" = $'POST /api/trading/notify\nGET /api/trading/{*}' ]
  [[ "$stderr" == *"skipped 0"* ]]
}
@test "extractor strips query/fragment and scheme+host, drops leading base, skips and counts non-literals" {
  d=$BATS_TEST_TMPDIR/ui; mkdir -p "$d/src/app"
  cat >"$d/src/app/x.service.ts" <<'TS'
this.http.get<Foo>("https://h.example/api/a/?token=s3cret#frag");
this.http.delete(`${this.base}/api/b/${id}/c/`, opts);
this.http.put(url, body);
this.http.get('/api/d' + id);
this.http.patch(
TS
  echo "this.http.get('/api/ignored')" >"$d/src/app/y.ts"
  run --separate-stderr scripts/extract-ts-endpoints.sh "$d"
  [ "$(jq -c '[.[] | .method + " " + .path]' <<<"$output")" = '["GET /api/a","DELETE /api/b/{*}/c"]' ]
  [[ "$stderr" == *"skipped 3"* ]]
  [[ "$output" != *s3cret* ]]
}
@test "extractor: ?/# inside \${..} is substituted before the cut; unbalanced is skipped; two calls per line; ignored dirs excluded" {
  d=$BATS_TEST_TMPDIR/ui2; mkdir -p "$d/src/app" "$d/src/node_modules/m" "$d/src/dist" "$d/src/.hid"
  cat >"$d/src/app/x.service.ts" <<'TS'
this.http.get(`${this.base}/api/x/${a ? b : c}/y?tok=zz`);
this.http.get('/api/one'); this.http.post<T>("/api/two", b);
this.http.get(`/api/${a ? `q` : r}/z`);
this.http.get(`/api/${ {b:1}.b }/c`);
TS
  for x in node_modules/m dist .hid; do echo "this.http.get('/api/no')" >"$d/src/$x/i.service.ts"; done
  echo "this.http.get('/api/no')" >"$d/src/app/.h.service.ts"
  run --separate-stderr scripts/extract-ts-endpoints.sh "$d"
  [ "$(jq -c '[.[] | .method + " " + .path]' <<<"$output")" = '["GET /api/x/{*}/y","GET /api/one","POST /api/two"]' ]
  [[ "$stderr" == *"skipped 2"* ]]
}
@test "build puts endpoints.json in the portal-ui tarball" {
  run bash -c "tar -xzOf '$OUT/portal-ui/build.tar.gz' endpoints.json | jq -r '.[].path'"
  [[ "$output" == *"/api/trading/notify"* ]]
}
@test "callers-of-endpoint: java and angular rows for notify" {
  run scripts/query.sh callers-of-endpoint path=/api/trading/notify
  rows=$(csv_rows "$output")
  [[ "$rows" == *"java,trading-app,com.acme.trading.TradeController#"* ]]
  [[ "$rows" == *"angular,portal-ui,src/app/notify.service.ts,"* ]]
  [[ "$rows" != *angular-unmatched* ]]
}
@test "path is normalised on input" {
  run scripts/query.sh callers-of-endpoint path=api/trading/notify/
  [[ "$(csv_rows "$output")" == *"angular,portal-ui,src/app/notify.service.ts,"* ]]
}
@test "GET /api/trading/{*} is angular-unmatched" {
  run scripts/query.sh callers-of-endpoint 'path=/api/trading/{id}'
  [[ "$(csv_rows "$output")" == *"angular-unmatched,portal-ui,src/app/notify.service.ts,"* ]]
}
@test "TsFile CALLS the shared Endpoint node" {
  run cypher_reader "MATCH (:TsFile {repo:'portal-ui'})-[c:CALLS]->(:Endpoint {method:'POST', path:'/api/trading/notify'})<-[:SERVES]-(:Method) RETURN count(c)"
  [ "${lines[-1]}" = 1 ]
}
@test "load.sh dies on malformed endpoints.json" {
  o=$BATS_TEST_TMPDIR/out; mkdir -p "$o"; cp -r "$OUT/portal-ui" "$o/"
  t=$BATS_TEST_TMPDIR/t; mkdir -p "$t"; tar -xzf "$o/portal-ui/build.tar.gz" -C "$t"
  echo '[{"file":"../x","line":1,"method":"GET","path":"/a"}]' >"$t/endpoints.json"
  tar -czf "$o/portal-ui/build.tar.gz" -C "$t" .
  run --separate-stderr scripts/load.sh --in "$o" --repos "$R" --apps "$A" --keep-writer
  [ "$status" -ne 0 ]; [[ "$stderr" == *"malformed endpoints.json"* ]]
}
@test "load.sh dies when status.json .repo does not match its directory or --repos" {
  o=$BATS_TEST_TMPDIR/out; mkdir -p "$o"; cp -r "$OUT/util-base" "$o/"
  mv "$o/util-base" "$o/util-notify"   # dir says util-notify, status.json says util-base
  run --separate-stderr scripts/load.sh --in "$o" --repos "$R" --apps "$A" --keep-writer
  [ "$status" -ne 0 ]; [[ "$stderr" == *"does not match its directory"* ]]
  rm -rf "$o"; mkdir -p "$o/fake"; jq '.repo="fake"' "$OUT/util-base/status.json" > "$o/fake/status.json"
  run --separate-stderr scripts/load.sh --in "$o" --repos "$R" --apps "$A" --keep-writer
  [ "$status" -ne 0 ]; [[ "$stderr" == *"is not in"* ]]
}
@test "load.sh dies on links or special files in a tarball" {
  o=$BATS_TEST_TMPDIR/out; mkdir -p "$o"; cp -r "$OUT/util-base" "$o/"
  t=$BATS_TEST_TMPDIR/t; mkdir -p "$t"; tar -xzf "$o/util-base/build.tar.gz" -C "$t"
  mkdir -p "$t/classes"; ln -s /etc/hostname "$t/classes/x.properties"
  tar -czf "$o/util-base/build.tar.gz" -C "$t" .
  run --separate-stderr scripts/load.sh --in "$o" --repos "$R" --apps "$A" --keep-writer
  [ "$status" -ne 0 ]; [[ "$stderr" == *"contains links or special files"* ]]
}
@test "a U+2028 in an endpoint path does not kill the load" {
  o=$BATS_TEST_TMPDIR/out; cp -r "$OUT" "$o"   # full set: leaves the writer in the same state as other loads
  t=$BATS_TEST_TMPDIR/t; mkdir -p "$t"; tar -xzf "$o/portal-ui/build.tar.gz" -C "$t"
  printf '[{"file":"a.ts","line":1,"method":"GET","path":"/a\u2028b"}]' >"$t/endpoints.json"
  tar -czf "$o/portal-ui/build.tar.gz" -C "$t" .
  run --separate-stderr scripts/load.sh --in "$o" --repos "$R" --apps "$A" --keep-writer
  [ "$status" -eq 0 ] || { echo "$stderr" >&2; false; }
}
