///|
pub(all) struct SuperframeSpec {
  beacon_order : Int // BO (0-15)
  superframe_order : Int // SO (0-15)
  final_cap_slot : Int // 0-15
  ble_enabled : Bool
  pan_coordinator : Bool
  association_permit : Bool
} derive(Eq, Debug)

///|
pub fn SuperframeSpec::new(
  beacon_order? : Int = 3,
  superframe_order? : Int = 3,
) -> SuperframeSpec {
  {
    beacon_order,
    superframe_order,
    final_cap_slot: 15,
    ble_enabled: false,
    pan_coordinator: true,
    association_permit: true,
  }
}

///|
pub fn SuperframeSpec::active_duration_ms(self : SuperframeSpec) -> Double {
  // aBaseSuperframeDuration * 2^SO = 15.36ms * 2^SO
  15.36 * (1 << self.superframe_order).to_double()
}

///|
pub fn SuperframeSpec::beacon_interval_ms(self : SuperframeSpec) -> Double {
  // aBaseSuperframeDuration * 2^BO = 15.36ms * 2^BO
  15.36 * (1 << self.beacon_order).to_double()
}

///|
pub fn SuperframeSpec::duty_cycle_percentage(self : SuperframeSpec) -> Double {
  if self.beacon_order >= 15 {
    100.0
  } else {
    let active = self.active_duration_ms()
    let total = self.beacon_interval_ms()
    active / total * 100.0
  }
}

///|
pub(all) struct GtsSlotAllocation {
  device_short_addr : UInt
  starting_slot : Int
  length_slots : Int
  direction_is_receive : Bool
} derive(Eq, Debug)

///|
pub(all) struct GtsManager {
  allocations : Array[GtsSlotAllocation]
} derive(Eq, Debug)

///|
pub fn GtsManager::new() -> GtsManager {
  { allocations: Array::new() }
}

///|
pub fn GtsManager::allocate_slot(
  self : GtsManager,
  device_short_addr : UInt,
  length_slots : Int,
  direction_is_receive : Bool,
) -> Int? {
  let mut current_slot = 15
  for i = 0; i < self.allocations.length(); i = i + 1 {
    current_slot = current_slot - self.allocations[i].length_slots
  }
  let start = current_slot - length_slots + 1
  if start < 7 {
    None // Not enough GTS slots available (CAP requires at least 8 slots)
  } else {
    let alloc : GtsSlotAllocation = {
      device_short_addr,
      starting_slot: start,
      length_slots,
      direction_is_receive,
    }
    self.allocations.push(alloc)
    Some(start)
  }
}
