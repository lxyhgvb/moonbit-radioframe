///|
pub(all) struct RouteEntry {
  destination : UInt
  next_hop : UInt
  hop_count : Int
  seq_num : Int
  expire_time_ms : UInt64
} derive(Eq, Debug)

///|
pub(all) struct RoutingTable {
  entries : Array[RouteEntry]
} derive(Eq, Debug)

///|
pub fn RoutingTable::new() -> RoutingTable {
  { entries: Array::new() }
}

///|
pub fn RoutingTable::add_route(
  self : RoutingTable,
  destination : UInt,
  next_hop : UInt,
  hop_count : Int,
  seq_num : Int,
  now_ms : UInt64,
  lifetime_ms? : UInt64 = 10000UL,
) -> Unit {
  let expire_time_ms = now_ms + lifetime_ms
  for i = 0; i < self.entries.length(); i = i + 1 {
    if self.entries[i].destination == destination {
      if seq_num > self.entries[i].seq_num ||
        (
          seq_num == self.entries[i].seq_num &&
          hop_count < self.entries[i].hop_count
        ) {
        self.entries[i] = {
          destination,
          next_hop,
          hop_count,
          seq_num,
          expire_time_ms,
        }
      }
      return
    }
  }
  self.entries.push({
    destination,
    next_hop,
    hop_count,
    seq_num,
    expire_time_ms,
  })
}

///|
pub fn RoutingTable::lookup_next_hop(
  self : RoutingTable,
  destination : UInt,
  now_ms : UInt64,
) -> UInt? {
  for i = 0; i < self.entries.length(); i = i + 1 {
    let entry = self.entries[i]
    if entry.destination == destination && now_ms < entry.expire_time_ms {
      return Some(entry.next_hop)
    }
  }
  None
}
