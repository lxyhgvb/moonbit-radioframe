///|
test "cli: PCAP exporter global and packet header generation" {
  let g_hdr = generate_pcap_global_header()
  assert_eq(g_hdr.length(), 24)
  assert_eq(g_hdr[0], (0xD4).to_byte())

  let p_hdr = generate_pcap_packet_header(18, 1500UL)
  assert_eq(p_hdr.length(), 16)
}

///|
test "cli: PCAP full transmission event export" {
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
  let pcap_bytes = export_events_to_pcap([ev])
  assert_eq(pcap_bytes.length(), 24 + 16 + 2)
}
