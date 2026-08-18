///|
test "mac: superframe spec duration and duty cycle" {
  let spec = SuperframeSpec::new(beacon_order=4, superframe_order=2)
  assert_eq(spec.active_duration_ms(), 61.44)
  assert_eq(spec.beacon_interval_ms(), 245.76)
  assert_eq(spec.duty_cycle_percentage(), 25.0)
}

///|
test "mac: GTS manager slot allocation" {
  let manager = GtsManager::new()
  let slot1 = manager.allocate_slot(0x0001U, 2, false)
  assert_eq(slot1, Some(14))

  let slot2 = manager.allocate_slot(0x0002U, 3, true)
  assert_eq(slot2, Some(11))
}
