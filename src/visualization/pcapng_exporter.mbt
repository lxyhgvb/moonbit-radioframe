///|
pub fn generate_pcapng_section_header_block() -> Bytes {
  let arr = Array::make(28, (0).to_byte())

  // Block Type: 0x0A0D0D0A (Section Header Block)
  arr[0] = (0x0A).to_byte()
  arr[1] = (0x0D).to_byte()
  arr[2] = (0x0D).to_byte()
  arr[3] = (0x0A).to_byte()

  // Block Total Length: 28 bytes
  arr[4] = (28).to_byte()
  arr[5] = (0).to_byte()
  arr[6] = (0).to_byte()
  arr[7] = (0).to_byte()

  // Byte Order Magic: 0x1A2B3C4D
  arr[8] = (0x1A).to_byte()
  arr[9] = (0x2B).to_byte()
  arr[10] = (0x3C).to_byte()
  arr[11] = (0x4D).to_byte()

  // Major 1, Minor 0
  arr[12] = (1).to_byte()
  arr[13] = (0).to_byte()
  arr[14] = (0).to_byte()
  arr[15] = (0).to_byte()

  // Section Length: -1 (unspecified)
  arr[16] = (0xFF).to_byte()
  arr[17] = (0xFF).to_byte()
  arr[18] = (0xFF).to_byte()
  arr[19] = (0xFF).to_byte()

  // Trailing Block Total Length: 28 bytes
  arr[24] = (28).to_byte()

  Bytes::from_array(arr)
}

///|
pub fn generate_pcapng_interface_description_block() -> Bytes {
  let arr = Array::make(20, (0).to_byte())

  // Block Type: 0x00000001 (Interface Description Block)
  arr[0] = (1).to_byte()

  // Block Total Length: 20 bytes
  arr[4] = (20).to_byte()

  // LinkType: 195 (IEEE 802.15.4 with FCS)
  arr[8] = (195).to_byte()

  // Reserved 2 bytes + SnapLen 65535
  arr[12] = (0xFF).to_byte()
  arr[13] = (0xFF).to_byte()

  // Trailing Block Total Length
  arr[16] = (20).to_byte()

  Bytes::from_array(arr)
}

///|
pub fn generate_pcapng_enhanced_packet_block(
  frame_bytes : Bytes,
  timestamp_ms : UInt64,
) -> Bytes {
  let raw_len = frame_bytes.length()
  let padded_len = (raw_len + 3) / 4 * 4
  let block_len = 32 + padded_len

  let arr = Array::make(block_len, (0).to_byte())

  // Block Type: 0x00000006 (Enhanced Packet Block)
  arr[0] = (6).to_byte()

  // Block Total Length
  arr[4] = (block_len & 0xFF).to_byte()
  arr[5] = ((block_len >> 8) & 0xFF).to_byte()

  // Interface ID 0
  arr[8] = (0).to_byte()

  // Timestamp High & Low
  let ts_high = (timestamp_ms >> 32).to_uint().reinterpret_as_int()
  let ts_low = (timestamp_ms & 0xFFFFFFFFUL).to_uint().reinterpret_as_int()

  arr[12] = (ts_high & 0xFF).to_byte()
  arr[13] = ((ts_high >> 8) & 0xFF).to_byte()
  arr[14] = ((ts_high >> 16) & 0xFF).to_byte()
  arr[15] = ((ts_high >> 24) & 0xFF).to_byte()

  arr[16] = (ts_low & 0xFF).to_byte()
  arr[17] = ((ts_low >> 8) & 0xFF).to_byte()
  arr[18] = ((ts_low >> 16) & 0xFF).to_byte()
  arr[19] = ((ts_low >> 24) & 0xFF).to_byte()

  // Captured Length
  arr[20] = (raw_len & 0xFF).to_byte()
  arr[21] = ((raw_len >> 8) & 0xFF).to_byte()

  // Original Length
  arr[24] = (raw_len & 0xFF).to_byte()
  arr[25] = ((raw_len >> 8) & 0xFF).to_byte()

  // Frame Bytes Payload
  for i = 0; i < raw_len; i = i + 1 {
    arr[28 + i] = frame_bytes[i]
  }

  // Trailing Block Total Length
  arr[block_len - 4] = (block_len & 0xFF).to_byte()
  arr[block_len - 3] = ((block_len >> 8) & 0xFF).to_byte()

  Bytes::from_array(arr)
}

///|
pub fn export_events_to_pcapng(
  events : Array[@channel.TransmissionEvent],
) -> Bytes {
  let shb = generate_pcapng_section_header_block()
  let idb = generate_pcapng_interface_description_block()

  let arr = Array::new(
    capacity=shb.length() + idb.length() + events.length() * 64,
  )

  for i = 0; i < shb.length(); i = i + 1 {
    arr.push(shb[i])
  }
  for i = 0; i < idb.length(); i = i + 1 {
    arr.push(idb[i])
  }

  for i = 0; i < events.length(); i = i + 1 {
    let ev = events[i]
    let epb = generate_pcapng_enhanced_packet_block(
      ev.frame_bytes,
      ev.send_timestamp_ms,
    )
    for j = 0; j < epb.length(); j = j + 1 {
      arr.push(epb[j])
    }
  }

  Bytes::from_array(arr)
}
