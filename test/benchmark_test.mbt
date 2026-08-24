///|
test "benchmark: 1000 iteration bitstream write and read performance" {
  let writer = @bitstream.BitWriter::new(capacity=1024, order=MsbFirst)
  for i = 0; i < 1000; i = i + 1 {
    let _ = writer.write_u32(0xABCDU, 16)
    let _ = writer.write_bit(true)
  }
  writer.align_to_byte()
  let bytes = writer.to_bytes()
  assert_true(bytes.length() > 2000)

  let reader = @bitstream.BitReader::new(bytes, order=MsbFirst)
  for i = 0; i < 1000; i = i + 1 {
    let val = reader.read_u32(16).unwrap()
    assert_eq(val, 0xABCDU)
    let bit = reader.read_bit().unwrap()
    assert_eq(bit, true)
  }
}

///|
test "benchmark: 1000 frame CRC16 FCS calculations" {
  let mut sum : UInt = 0U
  for i = 0; i < 1000; i = i + 1 {
    let sample = Bytes::from_array([
      (i & 0xFF).to_byte(),
      (0x02).to_byte(),
      (0x03).to_byte(),
      (0x04).to_byte(),
    ])
    sum = sum + @integrity.CRC16::compute_ieee802154_fcs(sample)
  }
  assert_true(sum > 0U)
}

///|
fn benchmark_ipv6_packet() -> @sixlowpan.Ipv6Packet {
  let source = @sixlowpan.Ipv6Address::from_bytes(
    Bytes::from_array(Array::make(16, (1).to_byte())),
  ).unwrap()
  let destination = @sixlowpan.Ipv6Address::from_bytes(
    Bytes::from_array(Array::make(16, (2).to_byte())),
  ).unwrap()
  let datagram : @sixlowpan.UdpDatagram = {
    source_port: 0xF0B1,
    destination_port: 0xF0B2,
    checksum: 0U,
    payload: Bytes::from_array(Array::make(64, (0xAB).to_byte())),
  }
  {
    traffic_class: 0,
    flow_label: 0U,
    next_header: 17,
    hop_limit: 64,
    src: source,
    dst: destination,
    payload: datagram.encode_with_ipv6_checksum(source, destination).unwrap(),
  }
}

///|
test "benchmark smoke: IPHC packet round trip" {
  let packet = benchmark_ipv6_packet()
  let compressed = @sixlowpan.compress_ipv6_packet(
    packet,
    @sixlowpan.CompressionConfig::default(),
  ).unwrap()
  let decoded = @sixlowpan.decompress_iphc_packet(compressed).unwrap()
  assert_eq(decoded.payload, packet.payload)
}

///|
test "benchmark smoke: fragment and reassemble packet" {
  let packet = benchmark_ipv6_packet()
  let compressed = @sixlowpan.compress_ipv6_packet(
    packet,
    @sixlowpan.CompressionConfig::default(),
  ).unwrap()
  let fragments = @sixlowpan.fragment_payload(compressed, 40, 0x6161U).unwrap()
  let reassembler = @sixlowpan.Reassembler::new()
  let mut result : Bytes? = None
  for i = fragments.length() - 1; i >= 0; i = i - 1 {
    match reassembler.push(fragments[i], 500UL) {
      Ok(@sixlowpan.Complete(bytes)) => result = Some(bytes)
      Ok(_) => ()
      Err(error) => fail(error)
    }
  }
  assert_eq(result.unwrap(), compressed)
}

///|
test (b : @bench.T) {
  let packet = benchmark_ipv6_packet()
  let compressed = @sixlowpan.compress_ipv6_packet(
    packet,
    @sixlowpan.CompressionConfig::default(),
  ).unwrap()
  b.bench(name="ipv6_udp_encode_decode", fn() {
    let encoded = packet.payload
    let decoded = @sixlowpan.decode_udp_datagram(
      encoded,
      packet.src,
      packet.dst,
    )
    b.keep(decoded.unwrap().payload.length())
  })
  b.bench(name="iphc_compress_decompress", fn() {
    let value = @sixlowpan.decompress_iphc_packet(compressed).unwrap()
    b.keep(value.payload.length())
  })
  b.bench(name="fragment_reverse_reassembly", fn() {
    let fragments = @sixlowpan.fragment_payload(compressed, 40, 0x6161U).unwrap()
    let reassembler = @sixlowpan.Reassembler::new()
    let mut result : Bytes? = None
    for i = fragments.length() - 1; i >= 0; i = i - 1 {
      match reassembler.push(fragments[i], 500UL) {
        Ok(@sixlowpan.Complete(bytes)) => result = Some(bytes)
        Ok(_) => ()
        Err(_) => ()
      }
    }
    b.keep(result.unwrap().length())
  })
}
