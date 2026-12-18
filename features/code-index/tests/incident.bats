bats_require_minimum_version 1.5.0
load helpers
setup_file() { load_fixtures; }
setup() { cd "$BATS_TEST_DIRNAME/.."; }

tt() { run scripts/query.sh tests-touching-type "fqn=$1"; rows="$(csv_rows "$output")"; }

@test "InjectMocks unit test is a certain link" {
  tt com.acme.notify.TradingNotificationService
  [[ "$rows" == *"trading-app,com.acme.trading.TradeControllerTest,certain,bytecode"* ]]
}
@test "XML context test may load the changed service (incident shape)" {
  tt com.acme.notify.TradingNotificationService
  [[ "$rows" == *"trading-app,com.acme.trading.NotifyFlowXmlIT,may-load,xml-context,1"* ]]
}
@test "XML Mockito mock is linked" {
  tt com.acme.notify.AuditClient
  [[ "$rows" == *"NotifyFlowXmlIT,certain,xml-mock"* ]]
}
@test "scan-based context test may load scanned component" {
  tt com.acme.notify.scan.NotifyScheduler
  [[ "$rows" == *"ScanContextIT,may-load,scan,0"* ]]
}
@test "unrelated test is not linked" {
  tt com.acme.notify.TradingNotificationService
  [[ "$rows" != *"MathTest"* ]]
}
@test "inner class resolves" {
  run scripts/query.sh impact-of-type 'fqn=com.acme.notify.TradingNotificationService$Formatter'
  [[ "$output" != *"not-in-index"* ]]
  [[ "$output" == *"com.acme.trading.TradeController"* ]]
}
@test "unknown FQN says not-in-index" {
  tt com.acme.DoesNotExist
  [[ "$rows" == *"not-in-index"* ]]
}

@test "inherited @ContextConfiguration links the concrete test" {
  tt com.acme.notify.TradingNotificationService
  [[ "$rows" == *"com.acme.trading.InheritedNotifyIT,may-load,xml-context,1"* ]]
}
