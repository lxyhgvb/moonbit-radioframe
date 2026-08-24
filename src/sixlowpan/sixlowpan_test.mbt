///|
test "sixlowpan: accepts and round-trips a 16-byte IPv6 address" {
  let raw = Bytes::from_array([
    (0x20).to_byte(),
    (0x01).to_byte(),
    (0x0D).to_byte(),
    (0xB8).to_byte(),
    (0).to_byte(),
    (0).to_byte(),
    (0).to_byte(),
    (0).to_byte(),
    (0).to_byte(),
    (0).to_byte(),
    (0).to_byte(),
    (0).to_byte(),
    (0).to_byte(),
    (0).to_byte(),
    (0).to_byte(),
    (1).to_byte(),
  ])
  let address = Ipv6Address::from_bytes(raw).unwrap()
  assert_eq(address.to_bytes(), raw)
}

///|
test "sixlowpan: rejects an IPv6 address with the wrong length" {
  let result = Ipv6Address::from_bytes(
    Bytes::from_array(Array::make(15, (0).to_byte())),
  )
  assert_true(result is Err(_))
}

///|
test "sixlowpan: derives a link-local address from an EUI-64 identifier" {
  let eui64 = Bytes::from_array([
    (0x02).to_byte(),
    (0x00).to_byte(),
    (0x00).to_byte(),
    (0xFF).to_byte(),
    (0xFE).to_byte(),
    (0x00).to_byte(),
    (0x00).to_byte(),
    (0x01).to_byte(),
  ])
  let address = Ipv6Address::link_local_from_eui64(eui64).unwrap()
  assert_eq(
    address.to_bytes(),
    Bytes::from_array([
      (0xFE).to_byte(),
      (0x80).to_byte(),
      (0).to_byte(),
      (0).to_byte(),
      (0).to_byte(),
      (0).to_byte(),
      (0).to_byte(),
      (0).to_byte(),
      (0).to_byte(),
      (0).to_byte(),
      (0).to_byte(),
      (0xFF).to_byte(),
      (0xFE).to_byte(),
      (0).to_byte(),
      (0).to_byte(),
      (1).to_byte(),
    ]),
  )
}

///|
test "sixlowpan: encodes and decodes an IPv6 packet header" {
  let source = Ipv6Address::from_bytes(
    Bytes::from_array(Array::make(16, (1).to_byte())),
  ).unwrap()
  let destination = Ipv6Address::from_bytes(
    Bytes::from_array(Array::make(16, (2).to_byte())),
  ).unwrap()
  let packet : Ipv6Packet = {
    traffic_class: 0x12,
    flow_label: 0xABCDEU,
    next_header: 17,
    hop_limit: 64,
    src: source,
    dst: destination,
    payload: Bytes::from_array([(0xAA).to_byte(), (0x55).to_byte()]),
  }
  let encoded = packet.encode().unwrap()
  assert_eq(encoded.length(), 42)
  let decoded = decode_ipv6_packet(encoded).unwrap()
  assert_eq(decoded.traffic_class, 0x12)
  assert_eq(decoded.flow_label, 0xABCDEU)
  assert_eq(decoded.next_header, 17)
  assert_eq(decoded.hop_limit, 64)
  assert_eq(decoded.src, source)
  assert_eq(decoded.dst, destination)
  assert_eq(decoded.payload.length(), 2)
}

///|
test "sixlowpan: rejects a truncated IPv6 header" {
  let truncated = Bytes::from_array(Array::make(39, (0).to_byte()))
  assert_true(decode_ipv6_packet(truncated) is Err(_))
}

///|
fn sample_ipv6_address(fill : Int) -> Ipv6Address {
  Ipv6Address::from_bytes(Bytes::from_array(Array::make(16, fill.to_byte()))).unwrap()
}

///|
test "sixlowpan: UDP round trip calculates and verifies the IPv6 checksum" {
  let source = sample_ipv6_address(1)
  let destination = sample_ipv6_address(2)
  let datagram : UdpDatagram = {
    source_port: 61616,
    destination_port: 61617,
    checksum: 0U,
    payload: Bytes::from_array([(0x48).to_byte(), (0x69).to_byte()]),
  }
  let encoded = datagram.encode_with_ipv6_checksum(source, destination).unwrap()
  assert_eq(encoded.length(), 10)
  let decoded = decode_udp_datagram(encoded, source, destination).unwrap()
  assert_eq(decoded.source_port, 61616)
  assert_eq(decoded.destination_port, 61617)
  assert_eq(decoded.payload, datagram.payload)
  assert_true(validate_udp_checksum(encoded, source, destination))
}

///|
test "sixlowpan: UDP accepts empty payloads and maximum port values" {
  let source = sample_ipv6_address(3)
  let destination = sample_ipv6_address(4)
  let datagram : UdpDatagram = {
    source_port: 0,
    destination_port: 65535,
    checksum: 0U,
    payload: Bytes::new(0),
  }
  let encoded = datagram.encode_with_ipv6_checksum(source, destination).unwrap()
  let decoded = decode_udp_datagram(encoded, source, destination).unwrap()
  assert_eq(decoded.source_port, 0)
  assert_eq(decoded.destination_port, 65535)
  assert_eq(decoded.payload.length(), 0)
}

///|
test "sixlowpan: UDP rejects corrupted checksums and inconsistent lengths" {
  let source = sample_ipv6_address(5)
  let destination = sample_ipv6_address(6)
  let datagram : UdpDatagram = {
    source_port: 1000,
    destination_port: 2000,
    checksum: 0U,
    payload: Bytes::from_array([
      (0x01).to_byte(),
      (0x02).to_byte(),
      (0x03).to_byte(),
    ]),
  }
  let encoded = datagram.encode_with_ipv6_checksum(source, destination).unwrap()
  let corrupted = encoded.to_array()
  corrupted[7] = (corrupted[7].to_int() ^ 0x01).to_byte()
  assert_true(
    decode_udp_datagram(Bytes::from_array(corrupted), source, destination)
    is Err(_),
  )
  let inconsistent = Bytes::from_array([
    (0x03).to_byte(),
    (0xE8).to_byte(),
    (0x07).to_byte(),
    (0xD0).to_byte(),
    (0).to_byte(),
    (0x09).to_byte(),
    (0).to_byte(),
    (0).to_byte(),
  ])
  assert_true(decode_udp_datagram(inconsistent, source, destination) is Err(_))
}

///|
fn sample_udp_packet(
  source : Ipv6Address,
  destination : Ipv6Address,
  source_port : Int,
  destination_port : Int,
) -> Ipv6Packet {
  let udp : UdpDatagram = {
    source_port,
    destination_port,
    checksum: 0U,
    payload: Bytes::from_array([
      (0x10).to_byte(),
      (0x20).to_byte(),
      (0x30).to_byte(),
      (0x40).to_byte(),
    ]),
  }
  {
    traffic_class: 0x12,
    flow_label: 0xABCDEU,
    next_header: 17,
    hop_limit: 32,
    src: source,
    dst: destination,
    payload: udp.encode_with_ipv6_checksum(source, destination).unwrap(),
  }
}

///|
test "sixlowpan: IPHC round-trips inline IPv6 and UDP fields" {
  let source = sample_ipv6_address(1)
  let destination = sample_ipv6_address(2)
  let packet = sample_udp_packet(source, destination, 61616, 61617)
  let compressed = compress_ipv6_packet(packet, CompressionConfig::default()).unwrap()
  let decoded = decompress_iphc_packet(compressed).unwrap()
  assert_eq(decoded.traffic_class, packet.traffic_class)
  assert_eq(decoded.flow_label, packet.flow_label)
  assert_eq(decoded.next_header, 17)
  assert_eq(decoded.hop_limit, packet.hop_limit)
  assert_eq(decoded.src, source)
  assert_eq(decoded.dst, destination)
  assert_eq(decoded.payload, packet.payload)
}

///|
test "sixlowpan: IPHC elides zero fields and compresses link-local IIDs" {
  let source = Ipv6Address::link_local_from_eui64(
    Bytes::from_array([
      (0x02).to_byte(),
      (0x00).to_byte(),
      (0x00).to_byte(),
      (0xFF).to_byte(),
      (0xFE).to_byte(),
      (0x00).to_byte(),
      (0x00).to_byte(),
      (0x01).to_byte(),
    ]),
  ).unwrap()
  let destination = Ipv6Address::from_bytes(
    Bytes::from_array([
      (0xFE).to_byte(),
      (0x80).to_byte(),
      (0).to_byte(),
      (0).to_byte(),
      (0).to_byte(),
      (0).to_byte(),
      (0).to_byte(),
      (0).to_byte(),
      (0).to_byte(),
      (0).to_byte(),
      (0).to_byte(),
      (0xFF).to_byte(),
      (0xFE).to_byte(),
      (0).to_byte(),
      (0x12).to_byte(),
      (0x34).to_byte(),
    ]),
  ).unwrap()
  let base = sample_udp_packet(source, destination, 0xF0B1, 0xF0B2)
  let packet : Ipv6Packet = {
    traffic_class: 0,
    flow_label: 0U,
    next_header: base.next_header,
    hop_limit: 64,
    src: base.src,
    dst: base.dst,
    payload: base.payload,
  }
  let compressed = compress_ipv6_packet(packet, CompressionConfig::default()).unwrap()
  assert_true(compressed.length() < packet.encode().unwrap().length())
  let decoded = decompress_iphc_packet(compressed).unwrap()
  assert_eq(decoded.src, source)
  assert_eq(decoded.dst, destination)
  assert_eq(decoded.traffic_class, 0)
  assert_eq(decoded.flow_label, 0U)
  assert_eq(decoded.hop_limit, 64)
}

///|
test "sixlowpan: dispatch classifies IPv6, IPHC, and fragments" {
  assert_eq(
    classify_dispatch(Bytes::from_array([(0x41).to_byte()])).unwrap(),
    Ipv6,
  )
  assert_eq(
    classify_dispatch(Bytes::from_array([(0x7B).to_byte()])).unwrap(),
    Iphc,
  )
  assert_eq(
    classify_dispatch(Bytes::from_array([(0xC0).to_byte()])).unwrap(),
    Frag1,
  )
  assert_eq(
    classify_dispatch(Bytes::from_array([(0xE0).to_byte()])).unwrap(),
    Fragn,
  )
  assert_true(classify_dispatch(Bytes::new(0)) is Err(_))
}

///|
test "sixlowpan: IPHC rejects stateful address contexts" {
  let packet = sample_udp_packet(
    sample_ipv6_address(1),
    sample_ipv6_address(2),
    1000,
    2000,
  )
  let compressed = compress_ipv6_packet(packet, CompressionConfig::default()).unwrap()
  let mutated = compressed.to_array()
  mutated[1] = (mutated[1].to_int() | 0x40).to_byte()
  assert_true(decompress_iphc_packet(Bytes::from_array(mutated)) is Err(_))
}

///|
fn sample_fragment_payload(length : Int, value : Int) -> Bytes {
  Bytes::from_array(Array::make(length, value.to_byte()))
}

///|
test "sixlowpan: fragments align non-final payloads and preserve RFC 4944 metadata" {
  let payload = sample_fragment_payload(30, 0xA5)
  let fragments = fragment_payload(payload, 15, 0xBEEFU, source_key=7U).unwrap()
  assert_true(fragments.length() >= 3)
  assert_eq(fragments[0].offset, 0)
  assert_true(fragments[0].payload.length() % 8 == 0)
  for i = 0; i < fragments.length(); i = i + 1 {
    let encoded = fragments[i].encode()
    assert_true(encoded.length() <= 15)
    let parsed = parse_fragment(encoded, source_key=7U).unwrap()
    assert_eq(parsed.tag, 0xBEEFU)
    assert_eq(parsed.datagram_size, 30)
    assert_eq(parsed.offset, fragments[i].offset)
    assert_eq(parsed.payload, fragments[i].payload)
  }
}

///|
test "sixlowpan: rejects invalid fragment sizes and MTUs" {
  assert_true(fragment_payload(Bytes::new(0), 15, 1U) is Err(_))
  assert_true(
    fragment_payload(sample_fragment_payload(2048, 1), 80, 1U) is Err(_),
  )
  assert_true(fragment_payload(sample_fragment_payload(20, 1), 7, 1U) is Err(_))
  assert_true(
    parse_fragment(Bytes::from_array([(0xC0).to_byte(), (0x10).to_byte()]))
    is Err(_),
  )
}

///|
test "sixlowpan: reassembles fragments in reverse order and accepts exact duplicates" {
  let payload = sample_fragment_payload(30, 0x5A)
  let fragments = fragment_payload(payload, 15, 0x1001U).unwrap()
  let reassembler = Reassembler::new(timeout_ms=100UL)
  let first_event = reassembler.push(fragments[0], 100UL).unwrap()
  assert_true(first_event is Accepted(_))
  let duplicate_event = reassembler.push(fragments[0], 101UL).unwrap()
  assert_eq(duplicate_event, Duplicate)
  let mut completed = false
  for index = fragments.length() - 1; index >= 1; index = index - 1 {
    let event = reassembler.push(fragments[index], 102UL).unwrap()
    match event {
      Complete(result) => {
        assert_eq(result, payload)
        completed = true
      }
      _ => ()
    }
  }
  assert_true(completed)
}

///|
test "sixlowpan: rejects overlapping fragments and expires stale state" {
  let payload = sample_fragment_payload(24, 0x33)
  let fragments = fragment_payload(payload, 15, 0x2002U).unwrap()
  let reassembler = Reassembler::new(timeout_ms=10UL)
  let _ = reassembler.push(fragments[0], 100UL).unwrap()
  let overlap : Fragment = {
    tag: 0x2002U,
    datagram_size: 24,
    offset: 4,
    source_key: 0U,
    payload: sample_fragment_payload(8, 0x44),
    is_first: false,
    is_last: false,
  }
  assert_true(reassembler.push(overlap, 101UL) is Err(_))
  assert_eq(reassembler.expire(111UL), 1)
}

///|
test "sixlowpan: bounds the number of active reassemblies" {
  let payload = sample_fragment_payload(24, 0x77)
  let fragments_a = fragment_payload(payload, 15, 0x3003U, source_key=1U).unwrap()
  let fragments_b = fragment_payload(payload, 15, 0x3004U, source_key=2U).unwrap()
  let reassembler = Reassembler::new(max_datagrams=1)
  let _ = reassembler.push(fragments_a[0], 0UL).unwrap()
  assert_true(reassembler.push(fragments_b[0], 0UL) is Err(_))
}
