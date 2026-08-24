///|
fn validate_ipv6_packet(packet : Ipv6Packet) -> Result[Unit, String] {
  if packet.traffic_class < 0 || packet.traffic_class > 0xFF {
    return Err("IPv6 traffic class must fit in 8 bits")
  }
  if packet.flow_label > 0xFFFFFU {
    return Err("IPv6 flow label must fit in 20 bits")
  }
  if packet.next_header < 0 || packet.next_header > 0xFF {
    return Err("IPv6 next header must fit in 8 bits")
  }
  if packet.hop_limit < 0 || packet.hop_limit > 0xFF {
    return Err("IPv6 hop limit must fit in 8 bits")
  }
  if packet.payload.length() > 0xFFFF {
    return Err("IPv6 payload exceeds the 16-bit length field")
  }
  Ok(())
}

///|
pub fn Ipv6Packet::encode(self : Ipv6Packet) -> Result[Bytes, String] {
  match validate_ipv6_packet(self) {
    Err(error) => Err(error)
    Ok(_) => {
      let payload_length = self.payload.length()
      let flow_label = self.flow_label
      let arr = Array::new(capacity=40 + payload_length)
      arr.push((0x60 | (self.traffic_class >> 4)).to_byte())
      arr.push(
        (((self.traffic_class & 0x0F) << 4) |
        ((flow_label >> 16).reinterpret_as_int() & 0x0F)).to_byte(),
      )
      arr.push((flow_label >> 8).to_byte())
      arr.push(flow_label.to_byte())
      arr.push((payload_length >> 8).to_byte())
      arr.push(payload_length.to_byte())
      arr.push(self.next_header.to_byte())
      arr.push(self.hop_limit.to_byte())
      for i = 0; i < 16; i = i + 1 {
        arr.push(self.src.bytes[i])
      }
      for i = 0; i < 16; i = i + 1 {
        arr.push(self.dst.bytes[i])
      }
      for i = 0; i < payload_length; i = i + 1 {
        arr.push(self.payload[i])
      }
      Ok(Bytes::from_array(arr))
    }
  }
}

///|
pub fn decode_ipv6_packet(bytes : Bytes) -> Result[Ipv6Packet, String] {
  if bytes.length() < 40 {
    return Err("IPv6 packet requires at least a 40-byte header")
  }
  if bytes[0].to_int() >> 4 != 6 {
    return Err("IPv6 packet has an invalid version")
  }
  let traffic_class = ((bytes[0].to_int() & 0x0F) << 4) |
    (bytes[1].to_int() >> 4)
  let flow_label = ((bytes[1].to_int() & 0x0F).reinterpret_as_uint() << 16) |
    (bytes[2].to_int().reinterpret_as_uint() << 8) |
    bytes[3].to_int().reinterpret_as_uint()
  let payload_length = (bytes[4].to_int() << 8) | bytes[5].to_int()
  if bytes.length() != 40 + payload_length {
    return Err("IPv6 payload length does not match the packet length")
  }
  let source = Ipv6Address::from_bytes(bytes.view(start=8, end=24).to_owned()).unwrap()
  let destination = Ipv6Address::from_bytes(
    bytes.view(start=24, end=40).to_owned(),
  ).unwrap()
  Ok({
    traffic_class,
    flow_label,
    next_header: bytes[6].to_int(),
    hop_limit: bytes[7].to_int(),
    src: source,
    dst: destination,
    payload: bytes.view(start=40).to_owned(),
  })
}
