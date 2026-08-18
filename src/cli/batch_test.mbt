///|
test "cli: batch packet trace analyzer" {
  let lines = ["FFFF", "6188013412ffff020001000405"]
  let report = analyze_packet_trace(lines)
  assert_eq(report.total_packets, 2)
}
