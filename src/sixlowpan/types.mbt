///|
pub(all) struct Ipv6Address {
  bytes : Bytes
} derive(Eq, Debug)

///|
pub fn Ipv6Address::from_bytes(bytes : Bytes) -> Result[Ipv6Address, String] {
  if bytes.length() != 16 {
    return Err("IPv6 address must contain exactly 16 bytes")
  }
  Ok({ bytes, })
}

///|
pub fn Ipv6Address::to_bytes(self : Ipv6Address) -> Bytes {
  self.bytes
}

///|
pub fn Ipv6Address::link_local_from_eui64(
  eui64 : Bytes,
) -> Result[Ipv6Address, String] {
  if eui64.length() != 8 {
    return Err("EUI-64 identifier must contain exactly 8 bytes")
  }
  let result = Array::new(capacity=16)
  result.push((0xFE).to_byte())
  result.push((0x80).to_byte())
  for i = 0; i < 6; i = i + 1 {
    result.push((0).to_byte())
  }
  for i = 0; i < 8; i = i + 1 {
    let value = eui64[i].to_int()
    result.push((if i == 0 { value ^ 0x02 } else { value }).to_byte())
  }
  Ipv6Address::from_bytes(Bytes::from_array(result))
}

///|
pub(all) struct Ipv6Packet {
  traffic_class : Int
  flow_label : UInt
  next_header : Int
  hop_limit : Int
  src : Ipv6Address
  dst : Ipv6Address
  payload : Bytes
} derive(Eq, Debug)

///|
pub(all) struct UdpDatagram {
  source_port : Int
  destination_port : Int
  checksum : UInt
  payload : Bytes
} derive(Eq, Debug)

///|
pub(all) struct CompressionConfig {
  compress_traffic : Bool
  compress_hop_limit : Bool
  compress_addresses : Bool
  compress_udp : Bool
} derive(Eq, Debug)

///|
pub fn CompressionConfig::default() -> CompressionConfig {
  {
    compress_traffic: true,
    compress_hop_limit: true,
    compress_addresses: true,
    compress_udp: true,
  }
}

///|
pub(all) enum SixlowpanDispatch {
  Ipv6
  Iphc
  Frag1
  Fragn
  Unsupported(Int)
} derive(Eq, Debug)

///|
pub(all) struct Fragment {
  tag : UInt
  datagram_size : Int
  offset : Int
  source_key : UInt
  payload : Bytes
  is_first : Bool
  is_last : Bool
} derive(Eq, Debug)

///|
pub(all) enum ReassemblyEvent {
  Accepted(Int)
  Complete(Bytes)
  Duplicate
} derive(Eq, Debug)
