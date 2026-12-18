load helpers

setup() {
  OUT="$BATS_TEST_TMPDIR/out"; STORE="$BATS_TEST_TMPDIR/store"; R="$BATS_TEST_TMPDIR/repos.yml"
  B="$BATS_TEST_DIRNAME/../scripts/build.sh"
  install_util_base
  : > "$R"; echo "repos:" > "$R"
  for n in util-notify trading-app broken-lib; do
    k=util; [ $n = trading-app ] && k=app
    printf '  - {name: %s, url: "%s", kind: %s, restricted: false, deployment: false}\n' "$n" "$(fixture_git $n)" $k >> "$R"
  done
  printf '  - {name: restricted-app, url: "%s", kind: app, restricted: true, deployment: false}\n' "$(fixture_git trading-app)" >> "$R"
  printf '  - {name: portal-ui, url: "%s", kind: angular, restricted: false, deployment: false}\n' "$(fixture_git portal-ui)" >> "$R"
}

@test "fresh build tars main+test outputs" {
  run "$B" --repos "$R" --out "$OUT" --store "$STORE" --only util-notify; [ "$status" -eq 0 ]
  run "$B" --repos "$R" --out "$OUT" --store "$STORE" --only trading-app; [ "$status" -eq 0 ]
  run jq -r .state "$OUT/trading-app/status.json"; [ "$output" = "fresh" ]
  run tar -tzf "$OUT/trading-app/build.tar.gz"
  [[ "$output" == *"test-classes/com/acme/trading/TradeControllerTest.class"* ]]
  [[ "$output" != *"resources/"* ]]
  [ -f "$STORE/trading-app.tar.gz" ] && [ -f "$STORE/trading-app.status.json" ]
}

@test "gitleaks finding excludes the file and is reported" {
  "$B" --repos "$R" --out "$OUT" --store "$STORE" --only util-notify
  run "$B" --repos "$R" --out "$OUT" --store "$STORE" --only trading-app; [ "$status" -eq 0 ]
  run tar -tzf "$OUT/trading-app/build.tar.gz"; [[ "$output" != *"leaked.properties"* ]]
  run jq length "$OUT/trading-app/gitleaks.json"; [ "$output" -ge 1 ]
}

@test "failed build with last-good is stale and reuses last good" {
  mkdir -p "$STORE"; tar -czf "$STORE/broken-lib.tar.gz" -C "$BATS_TEST_DIRNAME" helpers.bash
  echo '{"repo":"broken-lib","state":"fresh","commit":"abc","builtAt":"2026-01-01T00:00:00Z"}' > "$STORE/broken-lib.status.json"
  run "$B" --repos "$R" --out "$OUT" --store "$STORE" --only broken-lib
  [ "$status" -eq 0 ]
  run jq -r '.state,.commit' "$OUT/broken-lib/status.json"; [ "${lines[0]}" = "stale" ]; [ "${lines[1]}" = "abc" ]
  cmp "$STORE/broken-lib.tar.gz" "$OUT/broken-lib/build.tar.gz"
}

@test "failed build without last-good is missing, exit 3" {
  run "$B" --repos "$R" --out "$OUT" --store "$STORE" --only broken-lib
  [ "$status" -eq 3 ]; run jq -r .state "$OUT/broken-lib/status.json"; [ "$output" = "missing" ]
}

@test "restricted repo uploads only pom.xml" {
  run "$B" --repos "$R" --out "$OUT" --store "$STORE" --only restricted-app; [ "$status" -eq 0 ]
  run tar -tzf "$OUT/restricted-app/build.tar.gz"; [ "$output" = "pom.xml" ]
  run jq -r .state "$OUT/restricted-app/status.json"; [ "$output" = "excluded" ]
}

@test "angular repo ships src" {
  run "$B" --repos "$R" --out "$OUT" --store "$STORE" --only portal-ui; [ "$status" -eq 0 ]
  run tar -tzf "$OUT/portal-ui/build.tar.gz"; [[ "$output" == *"src/app/notify.service.ts"* ]]
}

@test "out dir with spaces works" {
  run "$B" --repos "$R" --out "$BATS_TMPDIR/out dir" --store "$STORE" --only util-notify
  [ "$status" -eq 0 ]; [ -f "$BATS_TMPDIR/out dir/util-notify/build.tar.gz" ]
}

@test "gitleaks report does not contain the secret" {
  "$B" --repos "$R" --out "$OUT" --store "$STORE" --only util-notify
  run "$B" --repos "$R" --out "$OUT" --store "$STORE" --only trading-app; [ "$status" -eq 0 ]
  tok=$(grep -oE 'ghp_[A-Za-z0-9]+' "$BATS_TEST_DIRNAME/../fixtures/repos/trading-app/src/main/resources/leaked.properties" | head -1)
  [ -n "$tok" ]
  ! grep -qF "$tok" "$OUT/trading-app/gitleaks.json"
}
@test "source dir without .git uses .index-commit as the commit" {
  d=$BATS_TEST_TMPDIR/pre/util-notify; mkdir -p "$(dirname "$d")"; cp -r "$(fixture_git util-notify)" "$d"; rm -rf "$d/.git"
  echo abcdef0123456789abcdef0123456789abcdef01 > "$d/.index-commit"
  printf 'repos:\n  - {name: util-notify, url: "%s", kind: util, restricted: false, deployment: false}\n' "$d" > "$BATS_TEST_TMPDIR/pre.yml"
  run scripts/build.sh --repos "$BATS_TEST_TMPDIR/pre.yml" --out "$BATS_TEST_TMPDIR/pout" --store "$BATS_TEST_TMPDIR/pstore"
  [ "$status" -eq 0 ]
  [ "$(jq -r .commit "$BATS_TEST_TMPDIR/pout/util-notify/status.json")" = abcdef0123456789abcdef0123456789abcdef01 ]
  echo 'zz; rm' > "$d/.index-commit"   # bad SHA: build fails closed (no stale copy -> missing, exit 3)
  run scripts/build.sh --repos "$BATS_TEST_TMPDIR/pre.yml" --out "$BATS_TEST_TMPDIR/pout2" --store "$BATS_TEST_TMPDIR/pstore2"
  [ "$status" -eq 3 ]
}
@test "restricted repo with a symlinked pom.xml ships no target content" {
  g=$(fixture_git trading-app); echo SYMLINK-TARGET-MARK > "$BATS_TEST_TMPDIR/target.txt"
  rm "$g/pom.xml"; ln -s "$BATS_TEST_TMPDIR/target.txt" "$g/pom.xml"
  git -C "$g" add -A; git -C "$g" -c user.name=f -c user.email=f@example.invalid commit -q -m symlink
  printf 'repos:\n  - {name: sym, url: "%s", kind: app, restricted: true, deployment: false}\n' "$g" > "$BATS_TEST_TMPDIR/sym.yml"
  run scripts/build.sh --repos "$BATS_TEST_TMPDIR/sym.yml" --out "$BATS_TEST_TMPDIR/sout" --store "$BATS_TEST_TMPDIR/sstore"
  [ "$status" -eq 0 ]
  run bash -c "tar -xzOf '$BATS_TEST_TMPDIR/sout/sym/build.tar.gz' | grep -c SYMLINK-TARGET-MARK"; [ "$output" = 0 ]
}

@test "restricted repo never serves a stale store tarball on failure" {
  mkdir -p "$STORE"; tar -czf "$STORE/restricted-app.tar.gz" -C "$BATS_TEST_DIRNAME" helpers.bash
  echo '{"repo":"restricted-app","state":"fresh","commit":"abc","builtAt":"2026-01-01T00:00:00Z"}' > "$STORE/restricted-app.status.json"
  sed -i 's#url: "[^"]*", kind: app, restricted: true#url: "/nonexistent/x", kind: app, restricted: true#' "$R"
  run "$B" --repos "$R" --out "$OUT" --store "$STORE" --only restricted-app
  [ "$status" -eq 3 ]
  run jq -r .state "$OUT/restricted-app/status.json"; [ "$output" = missing ]
  [ ! -e "$OUT/restricted-app/build.tar.gz" ]
}
