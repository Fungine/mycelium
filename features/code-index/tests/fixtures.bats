load helpers

FX="$BATS_TEST_DIRNAME/../fixtures/repos"

# Installs into the default ~/.m2 (shared by trading-app resolution).
@test "util-notify compiles and installs" {
  install_util_base
  run mvn -B -q -f "$FX/util-notify/pom.xml" -DskipTests install
  [ "$status" -eq 0 ]
}

@test "trading-app test-compiles" {
  run mvn -B -q -f "$FX/trading-app/pom.xml" -DskipTests test-compile
  [ "$status" -eq 0 ]
}

@test "broken-lib fails to compile" {
  run mvn -B -q -f "$FX/broken-lib/pom.xml" -DskipTests test-compile
  [ "$status" -ne 0 ]
}

@test "gitleaks finds the leaked token in trading-app" {
  run gitleaks detect --no-git -s "$FX/trading-app" -f json -r -
  [ "$status" -ne 0 ]
  [[ "$output" == *"github-pat"* ]]
}

@test "fixture_git makes a committed repo" {
  d=$(fixture_git portal-ui)
  [ -n "$(git -C "$d" log --oneline)" ]
}

@test "yaml fixtures and portal-ui calls exist" {
  grep -q 'kind: util' "$FX/../index-repos.fixture.yml"
  grep -q 'packaging: war' "$FX/../applications.fixture.yml"
  grep -q "/api/trading/notify" "$FX/portal-ui/src/app/notify.service.ts"
}
