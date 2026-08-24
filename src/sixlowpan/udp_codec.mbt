///|
fn validate_udp_datagram(datagram : UdpDatagram) -> Result[Unit, String] {
  if datagram.source_port < 0 || datagram.source_port > 0xFFFF {
    return Err("UDP source port must fit in 16 bits")
  }
  if datagram.destination_port < 0 || datagram.destination_port > 0xFFFF {
    return Err("UDP destination port must fit in 16 bits")
  }
  if datagram.checksum > 0xFFFFU {
    return Err("UDP checksum must fit in 16 bits")
  }
  if datagram.payload.length() > 0xFFFF - 8 {
    return Err("UDP payload exceeds the 16-bit length field")
  }
  Ok(())
}

///|
fn append_udp_bytes(
  arr : Array[Byte],
  datagram : UdpDatagram,
  checksum : UInt,
) -> Unit {
  let length = 8 + datagram.payload.length()
  arr.push((datagram.source_port >> 8).to_byte())
  arr.push(datagram.source_port.to_byte())
  arr.push((datagram.destination_port >> 8).to_byte())
  arr.push(datagram.destination_port.to_byte())
  arr.push((length >> 8).to_byte())
  arr.push(length.to_byte())
  arr.push((checksum >> 8).to_byte())
  arr.push(checksum.to_byte())
  for i = 0; i < datagram.payload.length(); i = i + 1 {
    arr.push(datagram.payload[i])
  }
}

///|
fn udp_checksum_input(
  datagram_bytes : Bytes,
  source : Ipv6Address,
  destination : Ipv6Address,
) -> Bytes {
  let arr = Array::new(capacity=40 + datagram_bytes.length())
  let source_bytes = source.to_bytes()
  let destination_bytes = destination.to_bytes()
  for i = 0; i < 16; i = i + 1 {
    arr.push(source_bytes[i])
  }
  for i = 0; i < 16; i = i + 1 {
    arr.push(destination_bytes[i])
  }
  let length = datagram_bytes.length()
  arr.push((0).to_byte())
  arr.push((0).to_byte())
  arr.push((length >> 8).to_byte())
  arr.push(length.to_byte())
  arr.push((0).to_byte())
  arr.push((0).to_byte())
  arr.push((0).to_byte())
  arr.push((17).to_byte())
  for i = 0; i < datagram_bytes.length(); i = i + 1 {
    arr.push(datagram_bytes[i])
  }
  Bytes::from_array(arr)
}

///|
pub fn UdpDatagram::encode_with_ipv6_checksum(
  self : UdpDatagram,
  source : Ipv6Address,
  destination : Ipv6Address,
) -> Result[Bytes, String] {
  match validate_udp_datagram(self) {
    Err(error) => Err(error)
    Ok(_) => {
      let without_checksum = Array::new(capacity=8 + self.payload.length())
      append_udp_bytes(without_checksum, self, 0U)
      let checksum = @integrity.compute_internet_checksum(
        udp_checksum_input(
          Bytes::from_array(without_checksum),
          source,
          destination,
        ),
      )
      let wire_checksum = if checksum == 0U { 0xFFFFU } else { checksum }
      let encoded = Array::new(capacity=8 + self.payload.length())
      append_udp_bytes(encoded, self, wire_checksum)
      Ok(Bytes::from_array(encoded))
    }
  }
}

///|
pub fn validate_udp_checksum(
  bytes : Bytes,
  source : Ipv6Address,
  destination : Ipv6Address,
) -> Bool {
  if bytes.length() < 8 {
    return false
  }
  let length = (bytes[4].to_int() << 8) | bytes[5].to_int()
  if length != bytes.length() || length < 8 {
    return false
  }
  @integrity.compute_internet_checksum(
    udp_checksum_input(bytes, source, destination),
  ) ==
  0U
}

///|
pub fn decode_udp_datagram(
  bytes : Bytes,
  source : Ipv6Address,
  destination : Ipv6Address,
) -> Result[UdpDatagram, String] {
  if bytes.length() < 8 {
    return Err("UDP datagram requires an 8-byte header")
  }
  let length = (bytes[4].to_int() << 8) | bytes[5].to_int()
  if length < 8 || length != bytes.length() {
    return Err("UDP length does not match the datagram length")
  }
  let datagram : UdpDatagram = {
    source_port: (bytes[0].to_int() << 8) | bytes[1].to_int(),
    destination_port: (bytes[2].to_int() << 8) | bytes[3].to_int(),
    checksum: (bytes[6].to_int().reinterpret_as_uint() << 8) |
    bytes[7].to_int().reinterpret_as_uint(),
    payload: bytes.view(start=8).to_owned(),
  }
  if !validate_udp_checksum(bytes, source, destination) {
    return Err("UDP checksum validation failed")
  }
  Ok(datagram)
}
