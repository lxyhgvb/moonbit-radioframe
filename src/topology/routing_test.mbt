///|
test "topology: AODV routing table insertion and next hop lookup" {
  let table = RoutingTable::new()
  table.add_route(0x0005U, 0x0002U, 2, 1, 1000UL)

  let next_hop = table.lookup_next_hop(0x0005U, 1500UL)
  assert_eq(next_hop, Some(0x0002U))

  let expired = table.lookup_next_hop(0x0005U, 12000UL)
  assert_eq(expired, None)
}
