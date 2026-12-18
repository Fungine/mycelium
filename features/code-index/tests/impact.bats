bats_require_minimum_version 1.5.0
load helpers
setup_file() { load_fixtures; }
setup() { cd "$BATS_TEST_DIRNAME/.."; }

@test "cross-repo caller of TradingNotificationService is found" {
  run scripts/query.sh impact-of-type fqn=com.acme.notify.TradingNotificationService
  [[ "$output" == *"trading-app"*"com.acme.trading.TradeController"* ]]
}
@test "placeholder types are resolved (one node per FQN per repo after Resolve)" {
  run cypher_reader "MATCH (t:Type {fqn:'com.acme.notify.TradingNotificationService'})<-[:CONTAINS]-(a:Artifact) RETURN count(DISTINCT a.repo)"
  [[ "$output" == *"1"* ]]
  run cypher_reader "MATCH (t:Type {fqn:'com.acme.notify.TradingNotificationService'})<-[:CONTAINS]-(a:Artifact) RETURN DISTINCT a.repo"
  [[ "$output" == *"util-notify"* ]]; [[ "$output" != *"trading-app"* ]]
}
@test "unknown FQN returns not-in-index" {
  run scripts/query.sh impact-of-type fqn=com.nope.Missing
  [[ "${lines[1]}" == "\"not-in-index\""* ]]; [ "${#lines[@]}" -eq 2 ]
}

@test "query.sh exits non-zero on failure, error on stderr" {
  run scripts/query.sh no-such-query; [ "$status" -ne 0 ]
  printf '// bad\nTHIS IS NOT CYPHER\n' > queries/zz-broken.cypher
  run --separate-stderr scripts/query.sh zz-broken; rm -f queries/zz-broken.cypher
  [ "$status" -ne 0 ]; [ -z "$output" ]; [ -n "$stderr" ]
}
