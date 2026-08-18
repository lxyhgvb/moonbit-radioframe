///|
test "mesh: ETX link estimator updates" {
  let etx = EtxLinkEstimator::new()
  etx.record_attempt(true)
  etx.record_attempt(true)
  etx.record_attempt(false)

  let val = etx.calculate_etx_x128()
  assert_true(val > 128)
}
