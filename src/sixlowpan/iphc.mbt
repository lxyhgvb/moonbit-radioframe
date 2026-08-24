///|
fn is_link_local(address : Ipv6Address) -> Bool {
  let bytes = address.to_bytes()
  if bytes[0].to_int() != 0xFE || bytes[1].to_int() != 0x80 {
    return false
  }
  for i = 2; i < 8; i = i + 1 {
    if bytes[i].to_int() != 0 {
      return false
    }
  }
  true
}

///|
fn can_use_16_bit_iid(address : Ipv6Address) -> Bool {
  let bytes = address.to_bytes()
  is_link_local(address) &&
  bytes[10].to_int() == 0 &&
  bytes[11].to_int() == 0xFF &&
  bytes[12].to_int() == 0xFE &&
  bytes[13].to_int() == 0
}

///|
fn can_use_64_bit_iid(address : Ipv6Address) -> Bool {
  is_link_local(address)
}

///|
fn append_iphc_address(
  arr : Array[Byte],
  address : Ipv6Address,
  mode : Int,
) -> Unit {
  let bytes = address.to_bytes()
  match mode {
    0 =>
      for i = 0; i < 16; i = i + 1 {
        arr.push(bytes[i])
      }
    1 =>
      for i = 8; i < 16; i = i + 1 {
        arr.push(bytes[i])
      }
    2 => {
      arr.push(bytes[14])
      arr.push(bytes[15])
    }
    _ => ()
  }
}

///|
fn link_local_from_short(short_address : Int) -> Ipv6Address {
  Ipv6Address::from_bytes(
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
      (short_address >> 8).to_byte(),
      short_address.to_byte(),
    ]),
  ).unwrap()
}

///|
fn decode_iphc_address(
  bytes : Bytes,
  offset : Int,
  mode : Int,
) -> Result[(Ipv6Address, Int), String] {
  match mode {
    0 => {
      if bytes.length() < offset + 16 {
        return Err("IPHC inline address is truncated")
      }
      Ok(
        (
          Ipv6Address::from_bytes(
            bytes.view(start=offset, end=offset + 16).to_owned(),
          ).unwrap(),
          offset + 16,
        ),
      )
    }
    1 => {
      if bytes.length() < offset + 8 {
        return Err("IPHC 64-bit IID is truncated")
      }
      let arr = Array::new(capacity=16)
      arr.push((0xFE).to_byte())
      arr.push((0x80).to_byte())
      for i = 0; i < 6; i = i + 1 {
        arr.push((0).to_byte())
      }
      for i = 0; i < 8; i = i + 1 {
        arr.push(bytes[offset + i])
      }
      Ok((Ipv6Address::from_bytes(Bytes::from_array(arr)).unwrap(), offset + 8))
    }
    2 => {
      if bytes.length() < offset + 2 {
        return Err("IPHC 16-bit IID is truncated")
      }
      let short_address = (bytes[offset].to_int() << 8) |
        bytes[offset + 1].to_int()
      Ok((link_local_from_short(short_address), offset + 2))
    }
    _ => Err("IPHC fully elided addresses require a link-layer context")
  }
}

///|
fn address_mode(address : Ipv6Address, enabled : Bool) -> Int {
  if !enabled {
    return 0
  }
  if can_use_16_bit_iid(address) {
    return 2
  }
  if can_use_64_bit_iid(address) {
    return 1
  }
  0
}

///|
fn append_udp_nhc(arr : Array[Byte], datagram : UdpDatagram) -> Unit {
  let source = datagram.source_port
  let destination = datagram.destination_port
  let port_mode = if source >= 0xF0B0 &&
    source <= 0xF0BF &&
    destination >= 0xF0B0 &&
    destination <= 0xF0BF {
    3
  } else if destination >= 0xF000 && destination <= 0xF0FF {
    1
  } else if source >= 0xF000 && source <= 0xF0FF {
    2
  } else {
    0
  }
  arr.push((0xF0 | port_mode).to_byte())
  match port_mode {
    0 => {
      arr.push((source >> 8).to_byte())
      arr.push(source.to_byte())
      arr.push((destination >> 8).to_byte())
      arr.push(destination.to_byte())
    }
    1 => {
      arr.push((source >> 8).to_byte())
      arr.push(source.to_byte())
      arr.push((destination - 0xF000).to_byte())
    }
    2 => {
      arr.push((source - 0xF000).to_byte())
      arr.push((destination >> 8).to_byte())
      arr.push(destination.to_byte())
    }
    _ => arr.push((((source - 0xF0B0) << 4) | (destination - 0xF0B0)).to_byte())
  }
  arr.push((datagram.checksum >> 8).to_byte())
  arr.push(datagram.checksum.to_byte())
  for i = 0; i < datagram.payload.length(); i = i + 1 {
    arr.push(datagram.payload[i])
  }
}

///|
fn decode_udp_nhc(
  bytes : Bytes,
  offset : Int,
  source : Ipv6Address,
  destination : Ipv6Address,
) -> Result[(Bytes, Int), String] {
  if bytes.length() < offset + 1 {
    return Err("UDP NHC header is truncated")
  }
  let nhc = bytes[offset].to_int()
  if (nhc & 0xF8) != 0xF0 {
    return Err("unsupported IPHC next-header compression")
  }
  if (nhc & 0x04) != 0 {
    return Err("UDP checksum elision is not supported")
  }
  let port_mode = nhc & 0x03
  let mut cursor = offset + 1
  let mut source_port = 0
  let mut destination_port = 0
  match port_mode {
    0 => {
      if bytes.length() < cursor + 4 {
        return Err("UDP NHC full ports are truncated")
      }
      source_port = (bytes[cursor].to_int() << 8) | bytes[cursor + 1].to_int()
      destination_port = (bytes[cursor + 2].to_int() << 8) |
        bytes[cursor + 3].to_int()
      cursor = cursor + 4
    }
    1 => {
      if bytes.length() < cursor + 3 {
        return Err("UDP NHC destination port is truncated")
      }
      source_port = (bytes[cursor].to_int() << 8) | bytes[cursor + 1].to_int()
      destination_port = 0xF000 | bytes[cursor + 2].to_int()
      cursor = cursor + 3
    }
    2 => {
      if bytes.length() < cursor + 3 {
        return Err("UDP NHC source port is truncated")
      }
      source_port = 0xF000 | bytes[cursor].to_int()
      destination_port = (bytes[cursor + 1].to_int() << 8) |
        bytes[cursor + 2].to_int()
      cursor = cursor + 3
    }
    _ => {
      if bytes.length() < cursor + 1 {
        return Err("UDP NHC compressed ports are truncated")
      }
      let ports = bytes[cursor].to_int()
      source_port = 0xF0B0 | (ports >> 4)
      destination_port = 0xF0B0 | (ports & 0x0F)
      cursor = cursor + 1
    }
  }
  if bytes.length() < cursor + 2 {
    return Err("UDP NHC checksum is truncated")
  }
  let checksum = (bytes[cursor].to_int().reinterpret_as_uint() << 8) |
    bytes[cursor + 1].to_int().reinterpret_as_uint()
  cursor = cursor + 2
  let payload = bytes.view(start=cursor).to_owned()
  let datagram : UdpDatagram = {
    source_port,
    destination_port,
    checksum,
    payload,
  }
  let udp_bytes = datagram.encode_with_checksum()
  if !validate_udp_checksum(udp_bytes, source, destination) {
    return Err("UDP NHC checksum validation failed")
  }
  Ok((udp_bytes, bytes.length()))
}

///|
pub fn UdpDatagram::encode_with_checksum(self : UdpDatagram) -> Bytes {
  let arr = Array::new(capacity=8 + self.payload.length())
  arr.push((self.source_port >> 8).to_byte())
  arr.push(self.source_port.to_byte())
  arr.push((self.destination_port >> 8).to_byte())
  arr.push(self.destination_port.to_byte())
  let length = 8 + self.payload.length()
  arr.push((length >> 8).to_byte())
  arr.push(length.to_byte())
  arr.push((self.checksum >> 8).to_byte())
  arr.push(self.checksum.to_byte())
  for i = 0; i < self.payload.length(); i = i + 1 {
    arr.push(self.payload[i])
  }
  Bytes::from_array(arr)
}

///|
pub fn compress_ipv6_packet(
  packet : Ipv6Packet,
  config : CompressionConfig,
) -> Result[Bytes, String] {
  match validate_ipv6_packet(packet) {
    Err(error) => Err(error)
    Ok(_) => {
      let tf = if config.compress_traffic &&
        packet.traffic_class == 0 &&
        packet.flow_label == 0U {
        3
      } else {
        0
      }
      let udp = if packet.next_header == 17 {
        match decode_udp_datagram(packet.payload, packet.src, packet.dst) {
          Ok(datagram) => Some(datagram)
          Err(error) =>
            if config.compress_udp {
              return Err(error)
            } else {
              None
            }
        }
      } else {
        None
      }
      let nh = if config.compress_udp && udp is Some(_) { 1 } else { 0 }
      let hlim = if config.compress_hop_limit {
        match packet.hop_limit {
          1 => 1
          64 => 2
          255 => 3
          _ => 0
        }
      } else {
        0
      }
      let source_mode = address_mode(packet.src, config.compress_addresses)
      let destination_mode = address_mode(packet.dst, config.compress_addresses)
      let arr = Array::new(capacity=64 + packet.payload.length())
      arr.push((0x60 | (tf << 3) | (nh << 2) | hlim).to_byte())
      arr.push(((source_mode << 4) | destination_mode).to_byte())
      if tf == 0 {
        let flow = packet.flow_label
        arr.push(packet.traffic_class.to_byte())
        arr.push(((flow >> 16).reinterpret_as_int() & 0x0F).to_byte())
        arr.push((flow >> 8).to_byte())
        arr.push(flow.to_byte())
      }
      if hlim == 0 {
        arr.push(packet.hop_limit.to_byte())
      }
      if nh == 0 {
        arr.push(packet.next_header.to_byte())
      }
      append_iphc_address(arr, packet.src, source_mode)
      append_iphc_address(arr, packet.dst, destination_mode)
      match udp {
        Some(datagram) => append_udp_nhc(arr, datagram)
        None =>
          for i = 0; i < packet.payload.length(); i = i + 1 {
            arr.push(packet.payload[i])
          }
      }
      Ok(Bytes::from_array(arr))
    }
  }
}

///|
pub fn decompress_iphc_packet(bytes : Bytes) -> Result[Ipv6Packet, String] {
  if bytes.length() < 2 {
    return Err("IPHC packet requires two dispatch bytes")
  }
  let first = bytes[0].to_int()
  if (first & 0xE0) != 0x60 {
    return Err("packet does not contain an IPHC dispatch")
  }
  let second = bytes[1].to_int()
  if (second & 0xC4) != 0 {
    return Err("stateful and multicast IPHC modes are not supported")
  }
  let tf = (first >> 3) & 0x03
  let nh = (first >> 2) & 0x01
  let hlim_mode = first & 0x03
  let mut cursor = 2
  let mut traffic_class : Int = 0
  let mut flow_label : UInt = 0U
  match tf {
    0 => {
      if bytes.length() < cursor + 4 {
        return Err("IPHC traffic fields are truncated")
      }
      traffic_class = bytes[cursor].to_int()
      flow_label = (
          (bytes[cursor + 1].to_int() & 0x0F).reinterpret_as_uint() << 16
        ) |
        (bytes[cursor + 2].to_int().reinterpret_as_uint() << 8) |
        bytes[cursor + 3].to_int().reinterpret_as_uint()
      cursor = cursor + 4
    }
    3 => {
      traffic_class = 0
      flow_label = 0U
    }
    _ => return Err("IPHC traffic-field mode is not supported")
  }
  let mut hop_limit : Int = 0
  match hlim_mode {
    0 => {
      if bytes.length() < cursor + 1 {
        return Err("IPHC inline hop limit is truncated")
      }
      hop_limit = bytes[cursor].to_int()
      cursor = cursor + 1
    }
    1 => hop_limit = 1
    2 => hop_limit = 64
    _ => hop_limit = 255
  }
  let source_mode = (second >> 4) & 0x03
  let destination_mode = second & 0x03
  let (source, after_source) = match
    decode_iphc_address(bytes, cursor, source_mode) {
    Ok(value) => value
    Err(error) => return Err(error)
  }
  let (destination, after_destination) = match
    decode_iphc_address(bytes, after_source, destination_mode) {
    Ok(value) => value
    Err(error) => return Err(error)
  }
  cursor = after_destination
  let mut next_header : Int = 0
  let mut payload : Bytes = Bytes::new(0)
  match nh {
    0 => {
      if bytes.length() < cursor + 1 {
        return Err("IPHC inline next header is truncated")
      }
      next_header = bytes[cursor].to_int()
      cursor = cursor + 1
      payload = bytes.view(start=cursor).to_owned()
    }
    _ => {
      let (udp_bytes, _) = match
        decode_udp_nhc(bytes, cursor, source, destination) {
        Ok(value) => value
        Err(error) => return Err(error)
      }
      next_header = 17
      payload = udp_bytes
    }
  }
  Ok({
    traffic_class,
    flow_label,
    next_header,
    hop_limit,
    src: source,
    dst: destination,
    payload,
  })
}
