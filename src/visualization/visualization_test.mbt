///|
test "visualization: ASCII topology grid rendering" {
  let graph = @topology.NetworkGraph::new()
  let n1 = @topology.WirelessNode::new(1U, { x: 0.0, y: 0.0, z: 0.0 })
  let n2 = @topology.WirelessNode::new(2U, { x: 10.0, y: 5.0, z: 0.0 })
  graph.add_node(n1)
  graph.add_node(n2)

  let grid_str = render_ascii_topology_grid(graph, width=20, height=5)
  assert_true(grid_str.contains("ASCII Grid"))
}

///|
test "visualization: PCAPNG block formatting and event export" {
  let shb = generate_pcapng_section_header_block()
  assert_eq(shb.length(), 28)

  let idb = generate_pcapng_interface_description_block()
  assert_eq(idb.length(), 20)

  let payload = Bytes::from_array([(0x01).to_byte(), (0x02).to_byte()])
  let ev : @channel.TransmissionEvent = {
    frame_id: 1U,
    frame_bytes: payload,
    sender_id: 1U,
    receiver_id: 2U,
    send_timestamp_ms: 1000UL,
    deliver_timestamp_ms: 1005UL,
    is_corrupted: false,
  }
  let pcapng_bytes = export_events_to_pcapng([ev])
  assert_true(pcapng_bytes.length() > 60)
}
