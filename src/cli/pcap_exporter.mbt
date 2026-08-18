///|
pub fn generate_pcap_global_header() -> Bytes {
  let arr = Array::make(24, (0).to_byte())

  // Magic number 0xa1b2c3d4 (Big Endian) or 0xd4c3b2a1 (Little Endian)
  arr[0] = (0xD4).to_byte()
  arr[1] = (0xC3).to_byte()
  arr[2] = (0xB2).to_byte()
  arr[3] = (0xA1).to_byte()

  // Major version 2, Minor version 4
  arr[4] = (0x02).to_byte()
  arr[5] = (0x00).to_byte()
  arr[6] = (0x04).to_byte()
  arr[7] = (0x00).to_byte()

  // Snaplen 65535
  arr[16] = (0xFF).to_byte()
  arr[17] = (0xFF).to_byte()
  arr[18] = (0x00).to_byte()
  arr[19] = (0x00).to_byte()

  // Network Link Type: 195 (IEEE 802.15.4 with FCS)
  arr[20] = (0xC3).to_byte() // 195 = 0x00C3
  arr[21] = (0x00).to_byte()
  arr[22] = (0x00).to_byte()
  arr[23] = (0x00).to_byte()

  Bytes::from_array(arr)
}

///|
pub fn generate_pcap_packet_header(
  packet_len : Int,
  timestamp_ms : UInt64,
) -> Bytes {
  let arr = Array::make(16, (0).to_byte())

  let ts_sec = (timestamp_ms / 1000UL).to_uint().reinterpret_as_int()
  let ts_usec = (timestamp_ms % 1000UL * 1000UL).to_uint().reinterpret_as_int()

  // Timestamp sec
  arr[0] = (ts_sec & 0xFF).to_byte()
  arr[1] = ((ts_sec >> 8) & 0xFF).to_byte()
  arr[2] = ((ts_sec >> 16) & 0xFF).to_byte()
  arr[3] = ((ts_sec >> 24) & 0xFF).to_byte()

  // Timestamp usec
  arr[4] = (ts_usec & 0xFF).to_byte()
  arr[5] = ((ts_usec >> 8) & 0xFF).to_byte()
  arr[6] = ((ts_usec >> 16) & 0xFF).to_byte()
  arr[7] = ((ts_usec >> 24) & 0xFF).to_byte()

  // Captured length
  arr[8] = (packet_len & 0xFF).to_byte()
  arr[9] = ((packet_len >> 8) & 0xFF).to_byte()
  arr[10] = ((packet_len >> 16) & 0xFF).to_byte()
  arr[11] = ((packet_len >> 24) & 0xFF).to_byte()

  // Original length
  arr[12] = (packet_len & 0xFF).to_byte()
  arr[13] = ((packet_len >> 8) & 0xFF).to_byte()
  arr[14] = ((packet_len >> 16) & 0xFF).to_byte()
  arr[15] = ((packet_len >> 24) & 0xFF).to_byte()

  Bytes::from_array(arr)
}

///|
pub fn export_events_to_pcap(
  events : Array[@channel.TransmissionEvent],
) -> Bytes {
  let global_hdr = generate_pcap_global_header()
  let total_len = global_hdr.length()
  let arr = Array::new(capacity=total_len + events.length() * 64)

  for i = 0; i < global_hdr.length(); i = i + 1 {
    arr.push(global_hdr[i])
  }

  for i = 0; i < events.length(); i = i + 1 {
    let ev = events[i]
    let pkt_hdr = generate_pcap_packet_header(
      ev.frame_bytes.length(),
      ev.send_timestamp_ms,
    )
    for j = 0; j < pkt_hdr.length(); j = j + 1 {
      arr.push(pkt_hdr[j])
    }
    for j = 0; j < ev.frame_bytes.length(); j = j + 1 {
      arr.push(ev.frame_bytes[j])
    }
  }

  Bytes::from_array(arr)
}
