///|
pub(all) struct SixlowpanMetrics {
  ipv6_length : Int
  compressed_length : Int
  frame_count : Int
  wire_length : Int
  fragment_header_bytes : Int
  compression_saved_bytes : Int
  compression_ratio_ppm : UInt
  payload_utilization_ppm : UInt
} derive(Eq, Debug)

///|
fn ratio_ppm(numerator : Int, denominator : Int) -> UInt {
  if numerator <= 0 || denominator <= 0 {
    return 0U
  }
  let value = numerator.reinterpret_as_uint() *
    1000000U /
    denominator.reinterpret_as_uint()
  if value > 1000000U {
    1000000U
  } else {
    value
  }
}

///|
pub fn measure_sixlowpan_datagram(
  packet : Ipv6Packet,
  config : SixlowpanTxConfig,
) -> Result[SixlowpanMetrics, String] {
  let encoded = match encode_sixlowpan_datagram(packet, config) {
    Ok(value) => value
    Err(error) => return Err(error)
  }
  let ipv6_length = match packet.encode() {
    Ok(value) => value.length()
    Err(error) => return Err(error)
  }
  let compressed_length = encoded.compressed.length()
  let saved = ipv6_length - compressed_length
  Ok({
    ipv6_length,
    compressed_length,
    frame_count: encoded.frame_count(),
    wire_length: encoded.wire_length(),
    fragment_header_bytes: encoded.fragment_header_bytes(),
    compression_saved_bytes: saved,
    compression_ratio_ppm: ratio_ppm(saved, ipv6_length),
    payload_utilization_ppm: encoded.payload_utilization_ppm(),
  })
}

///|
pub fn SixlowpanMetrics::wire_overhead_bytes(self : SixlowpanMetrics) -> Int {
  self.wire_length - self.compressed_length
}

///|
pub fn SixlowpanMetrics::compression_ratio_percent(
  self : SixlowpanMetrics,
) -> Double {
  self.compression_ratio_ppm.to_double() / 10000.0
}

///|
pub fn SixlowpanMetrics::payload_utilization_percent(
  self : SixlowpanMetrics,
) -> Double {
  self.payload_utilization_ppm.to_double() / 10000.0
}

///|
pub fn SixlowpanMetrics::has_fragment_overhead(self : SixlowpanMetrics) -> Bool {
  self.fragment_header_bytes > 0
}

///|
pub fn SixlowpanMetrics::fits_single_frame(self : SixlowpanMetrics) -> Bool {
  self.frame_count == 1 && self.fragment_header_bytes == 0
}

///|
pub fn SixlowpanMetrics::is_compressed(self : SixlowpanMetrics) -> Bool {
  self.compressed_length < self.ipv6_length
}

///|
pub fn SixlowpanMetrics::is_expanded(self : SixlowpanMetrics) -> Bool {
  self.compressed_length > self.ipv6_length
}

///|
pub fn SixlowpanMetrics::fragmentation_efficiency(
  self : SixlowpanMetrics,
) -> UInt {
  if self.wire_length == 0 {
    return 0U
  }
  self.compressed_length.reinterpret_as_uint() *
  1000000U /
  self.wire_length.reinterpret_as_uint()
}

///|
pub fn SixlowpanMetrics::summary(self : SixlowpanMetrics) -> String {
  "IPv6=" +
  self.ipv6_length.to_string() +
  " compressed=" +
  self.compressed_length.to_string() +
  " frames=" +
  self.frame_count.to_string() +
  " wire=" +
  self.wire_length.to_string() +
  " saved=" +
  self.compression_saved_bytes.to_string()
}

///|
pub fn sixlowpan_wire_length(
  compressed_length : Int,
  mtu : Int,
) -> Result[Int, String] {
  if compressed_length <= 0 {
    return Err("compressed 6LoWPAN datagram must not be empty")
  }
  if mtu < 5 || mtu > 127 {
    return Err("6LoWPAN MTU must be between 5 and 127 bytes")
  }
  if compressed_length <= mtu {
    return Ok(compressed_length)
  }
  let first_capacity = (mtu - 4) / 8 * 8
  let continuation_capacity = (mtu - 5) / 8 * 8
  if first_capacity < 8 || continuation_capacity < 8 {
    return Err("MTU cannot carry aligned continuation fragments")
  }
  let mut remaining = compressed_length
  let mut wire_length = 0
  let mut first = true
  while remaining > 0 {
    let capacity = if first { first_capacity } else { continuation_capacity }
    let payload = if remaining < capacity { remaining } else { capacity }
    let header = if first { 4 } else { 5 }
    wire_length = wire_length + header + payload
    remaining = remaining - payload
    first = false
  }
  Ok(wire_length)
}

///|
pub fn sixlowpan_fragment_count(
  compressed_length : Int,
  mtu : Int,
) -> Result[Int, String] {
  match sixlowpan_wire_length(compressed_length, mtu) {
    Ok(_) => ()
    Err(error) => return Err(error)
  }
  if compressed_length <= mtu {
    return Ok(1)
  }
  let first_capacity = (mtu - 4) / 8 * 8
  let continuation_capacity = (mtu - 5) / 8 * 8
  let mut remaining = compressed_length
  let mut count = 0
  let mut first = true
  while remaining > 0 {
    let capacity = if first { first_capacity } else { continuation_capacity }
    let payload = if remaining < capacity { remaining } else { capacity }
    remaining = remaining - payload
    count = count + 1
    first = false
  }
  if count <= 0 {
    Err("fragmentation produced an empty wire image")
  } else {
    Ok(count)
  }
}

///|
pub fn sixlowpan_compression_ratio(
  original_length : Int,
  compressed_length : Int,
) -> Result[UInt, String] {
  if original_length <= 0 || compressed_length < 0 {
    return Err("packet lengths must be non-negative and non-empty")
  }
  if compressed_length >= original_length {
    return Ok(0U)
  }
  Ok(ratio_ppm(original_length - compressed_length, original_length))
}

///|
pub fn sixlowpan_validate_frame_budget(
  compressed_length : Int,
  mtu : Int,
  expected_wire_length : Int,
) -> Result[Bool, String] {
  let actual = match sixlowpan_wire_length(compressed_length, mtu) {
    Ok(value) => value
    Err(error) => return Err(error)
  }
  if expected_wire_length < 0 {
    return Err("expected wire length cannot be negative")
  }
  Ok(actual == expected_wire_length)
}
