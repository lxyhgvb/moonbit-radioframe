///|
fn pipeline_sample_packet(payload_length? : Int = 96) -> Ipv6Packet {
  let source = Ipv6Address::from_bytes(
    Bytes::from_array(Array::make(16, (1).to_byte())),
  ).unwrap()
  let destination = Ipv6Address::from_bytes(
    Bytes::from_array(Array::make(16, (2).to_byte())),
  ).unwrap()
  let udp : UdpDatagram = {
    source_port: 0xF0B1,
    destination_port: 0xF0B2,
    checksum: 0U,
    payload: Bytes::from_array(Array::make(payload_length, (0xA5).to_byte())),
  }
  {
    traffic_class: 0,
    flow_label: 0U,
    next_header: 17,
    hop_limit: 64,
    src: source,
    dst: destination,
    payload: udp.encode_with_ipv6_checksum(source, destination).unwrap(),
  }
}

///|
test "sixlowpan pipeline: emits a single unfragmented frame when it fits" {
  let plan = SixlowpanTxConfig::default().with_mtu(127).unwrap()
  let encoded = encode_sixlowpan_datagram(
    pipeline_sample_packet(payload_length=16),
    plan,
  ).unwrap()
  assert_eq(encoded.frame_count(), 1)
  assert_true(!encoded.is_fragmented())
  assert_eq(encoded.fragment_count(), 0)
  assert_eq(encoded.frame(0).unwrap(), encoded.compressed_payload())
}

///|
test "sixlowpan pipeline: sends fragments and receives them out of order" {
  let plan = SixlowpanTxConfig::default().with_mtu(20).unwrap()
  let encoded = encode_sixlowpan_datagram(pipeline_sample_packet(), plan).unwrap()
  assert_true(encoded.is_fragmented())
  assert_true(encoded.frame_count() > 2)
  let receiver = SixlowpanReceiver::new()
  let mut completed : Ipv6Packet? = None
  for i = encoded.frame_count() - 1; i >= 0; i = i - 1 {
    match receiver.push(encoded.frame(i).unwrap(), 1000UL + i.to_uint64()) {
      Ok(Packet(packet)) => completed = Some(packet)
      Ok(_) => ()
      Err(_) => fail("pipeline receive failed")
    }
  }
  assert_eq(completed.unwrap(), pipeline_sample_packet())
}

///|
test "sixlowpan pipeline: rejects invalid transport configuration" {
  assert_true(SixlowpanTxConfig::default().with_mtu(4) is Err(_))
  assert_true(SixlowpanTxConfig::default().with_tag(0x10000U) is Err(_))
  assert_true(
    SixlowpanTxConfig::default().with_source_key(0x1000000U) is Err(_),
  )
  assert_true(
    encode_sixlowpan_datagram(
      pipeline_sample_packet(),
      SixlowpanTxConfig::default().with_mtu(20).unwrap(),
    )
    is Ok(_),
  )
}

///|
test "sixlowpan pipeline: reports duplicate and expiration events" {
  let plan = SixlowpanTxConfig::default().with_mtu(20).unwrap()
  let encoded = encode_sixlowpan_datagram(pipeline_sample_packet(), plan).unwrap()
  let receiver = SixlowpanReceiver::new(timeout_ms=10UL)
  let first = receiver.push(encoded.frame(0).unwrap(), 100UL).unwrap()
  assert_true(first is Accepted(_))
  assert_eq(receiver.push(encoded.frame(0).unwrap(), 101UL).unwrap(), Duplicate)
  assert_eq(receiver.expire(111UL), 1)
  assert_eq(receiver.active_datagrams(), 0)
}

///|
test "sixlowpan pipeline: exposes safe plan and frame metadata" {
  let plan = SixlowpanTxConfig::default().with_mtu(20).unwrap()
  assert_eq(plan.mtu, 20)
  assert_eq(plan.tag, 0U)
  assert_eq(plan.source_key, 0U)
  let encoded = encode_sixlowpan_datagram(pipeline_sample_packet(), plan).unwrap()
  assert_eq(
    encoded.original_length(),
    40 + encoded.original_packet().payload.length(),
  )
  assert_eq(encoded.compressed_length(), encoded.compressed_payload().length())
  assert_true(encoded.fragment_count() > 0)
  assert_true(encoded.frame(0) is Ok(_))
  assert_true(encoded.frame(-1) is Err(_))
  assert_true(encoded.frame(encoded.frame_count()) is Err(_))
  assert_eq(encoded.first_frame().unwrap(), encoded.frame(0).unwrap())
  assert_eq(
    encoded.last_frame().unwrap(),
    encoded.frame(encoded.frame_count() - 1).unwrap(),
  )
  assert_true(encoded.first_fragment() is Ok(_))
  assert_true(encoded.last_fragment() is Ok(_))
}

///|
test "sixlowpan metrics: accounts for compression, headers, and utilization" {
  let plan = SixlowpanTxConfig::default().with_mtu(20).unwrap()
  let metrics = measure_sixlowpan_datagram(pipeline_sample_packet(), plan).unwrap()
  assert_true(metrics.ipv6_length > metrics.compressed_length)
  assert_true(metrics.frame_count > 1)
  assert_true(metrics.wire_length >= metrics.compressed_length)
  assert_true(metrics.fragment_header_bytes > 0)
  assert_true(metrics.compression_saved_bytes > 0)
  assert_true(metrics.payload_utilization_ppm > 0U)
  assert_true(metrics.payload_utilization_ppm <= 1000000U)
  assert_true(metrics.compression_ratio_ppm > 0U)
}
