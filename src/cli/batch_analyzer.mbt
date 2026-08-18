///|
pub(all) struct TraceAnalysisReport {
  total_packets : Int
  valid_frames : Int
  crc_error_frames : Int
  avg_payload_bytes : Double
} derive(Eq, Debug)

///|
pub fn analyze_packet_trace(hex_lines : Array[String]) -> TraceAnalysisReport {
  let mut total = 0
  let mut valid = 0
  let mut crc_err = 0
  let mut total_payload = 0

  for i = 0; i < hex_lines.length(); i = i + 1 {
    let line = hex_lines[i]
    if line.length() > 0 {
      total = total + 1
      match hex_to_bytes(line) {
        Ok(bytes) =>
          match @frame.decode_mac_frame(bytes) {
            Ok(mac_frame) => {
              valid = valid + 1
              total_payload = total_payload + mac_frame.payload.length()
            }
            Err(_) => crc_err = crc_err + 1
          }
        Err(_) => crc_err = crc_err + 1
      }
    }
  }

  let avg_payload = if valid > 0 {
    total_payload.to_double() / valid.to_double()
  } else {
    0.0
  }

  {
    total_packets: total,
    valid_frames: valid,
    crc_error_frames: crc_err,
    avg_payload_bytes: avg_payload,
  }
}
