///|
pub(all) struct SixlowpanTxConfig {
  compression : CompressionConfig
  mtu : Int
  tag : UInt
  source_key : UInt
} derive(Debug)

///|
pub fn SixlowpanTxConfig::default() -> SixlowpanTxConfig {
  {
    compression: CompressionConfig::default(),
    mtu: 80,
    tag: 0U,
    source_key: 0U,
  }
}

///|
pub fn SixlowpanTxConfig::with_mtu(
  self : SixlowpanTxConfig,
  mtu : Int,
) -> Result[SixlowpanTxConfig, String] {
  if mtu < 5 {
    return Err("6LoWPAN transmission MTU must be at least 5 bytes")
  }
  if mtu > 127 {
    return Err("IEEE 802.15.4 transmission MTU cannot exceed 127 bytes")
  }
  Ok({
    compression: self.compression,
    mtu,
    tag: self.tag,
    source_key: self.source_key,
  })
}

///|
pub fn SixlowpanTxConfig::with_tag(
  self : SixlowpanTxConfig,
  tag : UInt,
) -> Result[SixlowpanTxConfig, String] {
  if tag > 0xFFFFU {
    return Err("6LoWPAN transmission tag must fit in 16 bits")
  }
  Ok({
    compression: self.compression,
    mtu: self.mtu,
    tag,
    source_key: self.source_key,
  })
}

///|
pub fn SixlowpanTxConfig::with_source_key(
  self : SixlowpanTxConfig,
  source_key : UInt,
) -> Result[SixlowpanTxConfig, String] {
  if source_key > 0xFFFFFFU {
    return Err("6LoWPAN source key must fit in 24 bits")
  }
  Ok({ compression: self.compression, mtu: self.mtu, tag: self.tag, source_key })
}

///|
pub fn SixlowpanTxConfig::with_compression(
  self : SixlowpanTxConfig,
  compression : CompressionConfig,
) -> SixlowpanTxConfig {
  { compression, mtu: self.mtu, tag: self.tag, source_key: self.source_key }
}

///|
pub fn SixlowpanTxConfig::requires_fragmentation(
  self : SixlowpanTxConfig,
  compressed_length : Int,
) -> Bool {
  compressed_length > self.mtu
}

///|
pub struct SixlowpanDatagram {
  original : Ipv6Packet
  compressed : Bytes
  frames : Array[Bytes]
  fragments : Array[Fragment]
} derive(Debug)

///|
fn encode_fragment_frames(fragments : Array[Fragment]) -> Array[Bytes] {
  let frames = Array::new(capacity=fragments.length())
  for fragment in fragments {
    frames.push(fragment.encode())
  }
  frames
}

///|
pub fn encode_sixlowpan_datagram(
  packet : Ipv6Packet,
  config : SixlowpanTxConfig,
) -> Result[SixlowpanDatagram, String] {
  match packet.encode() {
    Err(error) => Err(error)
    Ok(_) => {
      let compressed = match compress_ipv6_packet(packet, config.compression) {
        Ok(value) => value
        Err(error) => return Err(error)
      }
      if compressed.length() <= config.mtu {
        let frames = Array::new(capacity=1)
        frames.push(compressed)
        return Ok({
          original: packet,
          compressed,
          frames,
          fragments: Array::new(),
        })
      }
      let fragments = match
        fragment_payload(
          compressed,
          config.mtu,
          config.tag,
          source_key=config.source_key,
        ) {
        Ok(value) => value
        Err(error) => return Err(error)
      }
      Ok({
        original: packet,
        compressed,
        frames: encode_fragment_frames(fragments),
        fragments,
      })
    }
  }
}

///|
pub fn SixlowpanDatagram::frame_count(self : SixlowpanDatagram) -> Int {
  self.frames.length()
}

///|
pub fn SixlowpanDatagram::original_length(self : SixlowpanDatagram) -> Int {
  self.original.encode().unwrap().length()
}

///|
pub fn SixlowpanDatagram::compressed_length(self : SixlowpanDatagram) -> Int {
  self.compressed.length()
}

///|
pub fn SixlowpanDatagram::compressed_payload(self : SixlowpanDatagram) -> Bytes {
  self.compressed
}

///|
pub fn SixlowpanDatagram::original_packet(
  self : SixlowpanDatagram,
) -> Ipv6Packet {
  self.original
}

///|
pub fn SixlowpanDatagram::fragment_count(self : SixlowpanDatagram) -> Int {
  self.fragments.length()
}

///|
pub fn SixlowpanDatagram::frame(
  self : SixlowpanDatagram,
  index : Int,
) -> Result[Bytes, String] {
  if index < 0 || index >= self.frames.length() {
    return Err("6LoWPAN frame index is outside the encoded datagram")
  }
  Ok(self.frames[index])
}

///|
pub fn SixlowpanDatagram::fragment(
  self : SixlowpanDatagram,
  index : Int,
) -> Result[Fragment, String] {
  if index < 0 || index >= self.fragments.length() {
    return Err("6LoWPAN fragment index is outside the encoded datagram")
  }
  Ok(self.fragments[index])
}

///|
pub fn SixlowpanDatagram::has_frame(
  self : SixlowpanDatagram,
  frame : Bytes,
) -> Bool {
  for candidate in self.frames {
    if candidate == frame {
      return true
    }
  }
  false
}

///|
pub fn SixlowpanDatagram::has_fragment(
  self : SixlowpanDatagram,
  tag : UInt,
  offset : Int,
) -> Bool {
  for fragment in self.fragments {
    if fragment.tag == tag && fragment.offset == offset {
      return true
    }
  }
  false
}

///|
pub fn SixlowpanDatagram::first_frame(
  self : SixlowpanDatagram,
) -> Result[Bytes, String] {
  self.frame(0)
}

///|
pub fn SixlowpanDatagram::last_frame(
  self : SixlowpanDatagram,
) -> Result[Bytes, String] {
  self.frame(self.frames.length() - 1)
}

///|
pub fn SixlowpanDatagram::first_fragment(
  self : SixlowpanDatagram,
) -> Result[Fragment, String] {
  self.fragment(0)
}

///|
pub fn SixlowpanDatagram::last_fragment(
  self : SixlowpanDatagram,
) -> Result[Fragment, String] {
  self.fragment(self.fragments.length() - 1)
}

///|
pub fn SixlowpanDatagram::is_fragmented(self : SixlowpanDatagram) -> Bool {
  self.fragments.length() > 0
}

///|
pub fn SixlowpanDatagram::wire_length(self : SixlowpanDatagram) -> Int {
  let mut length = 0
  for frame in self.frames {
    length = length + frame.length()
  }
  length
}

///|
pub fn SixlowpanDatagram::compression_saved_bytes(
  self : SixlowpanDatagram,
) -> Int {
  self.original.encode().unwrap().length() - self.compressed.length()
}

///|
pub fn SixlowpanDatagram::fragment_header_bytes(
  self : SixlowpanDatagram,
) -> Int {
  if !self.is_fragmented() {
    return 0
  }
  self.wire_length() - self.compressed.length()
}

///|
pub fn SixlowpanDatagram::payload_utilization_ppm(
  self : SixlowpanDatagram,
) -> UInt {
  let wire_length = self.wire_length()
  if wire_length == 0 {
    return 0U
  }
  self.compressed.length().reinterpret_as_uint() *
  1000000U /
  wire_length.reinterpret_as_uint()
}

///|
pub(all) enum SixlowpanReceiveEvent {
  Accepted(Int)
  Packet(Ipv6Packet)
  Duplicate
} derive(Eq, Debug)

///|
pub struct SixlowpanReceiver {
  priv reassembler : Reassembler
} derive(Debug)

///|
pub fn SixlowpanReceiver::new(
  max_datagrams? : Int = 8,
  timeout_ms? : UInt64 = 60000UL,
) -> SixlowpanReceiver {
  { reassembler: Reassembler::new(max_datagrams~, timeout_ms~) }
}

///|
pub fn SixlowpanReceiver::push(
  self : SixlowpanReceiver,
  frame : Bytes,
  now_ms : UInt64,
  source_key? : UInt = 0U,
) -> Result[SixlowpanReceiveEvent, String] {
  match classify_dispatch(frame) {
    Err(error) => Err(error)
    Ok(Ipv6) | Ok(Iphc) =>
      match decode_sixlowpan(frame) {
        Ok(packet) => Ok(Packet(packet))
        Err(error) => Err(error)
      }
    Ok(Frag1) | Ok(Fragn) => {
      let fragment = match parse_fragment(frame, source_key~) {
        Ok(value) => value
        Err(error) => return Err(error)
      }
      match self.reassembler.push(fragment, now_ms) {
        Err(error) => Err(error)
        Ok(Accepted(count)) => Ok(Accepted(count))
        Ok(Duplicate) => Ok(Duplicate)
        Ok(Complete(bytes)) =>
          match decode_sixlowpan(bytes) {
            Ok(packet) => Ok(Packet(packet))
            Err(error) => Err(error)
          }
      }
    }
    Ok(Unsupported(value)) =>
      Err("unsupported 6LoWPAN dispatch: " + value.to_string())
  }
}

///|
pub fn SixlowpanReceiver::expire(
  self : SixlowpanReceiver,
  now_ms : UInt64,
) -> Int {
  self.reassembler.expire(now_ms)
}

///|
pub fn SixlowpanReceiver::active_datagrams(self : SixlowpanReceiver) -> Int {
  self.reassembler.active_count()
}

///|
pub fn SixlowpanReceiver::reset(self : SixlowpanReceiver) -> Unit {
  self.reassembler.clear()
}
