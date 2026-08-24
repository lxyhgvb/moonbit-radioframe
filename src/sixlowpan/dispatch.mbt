///|
pub fn classify_dispatch(bytes : Bytes) -> Result[SixlowpanDispatch, String] {
  if bytes.length() == 0 {
    return Err("6LoWPAN payload is empty")
  }
  let dispatch = bytes[0].to_int()
  if dispatch == 0x41 {
    return Ok(Ipv6)
  }
  if (dispatch & 0xE0) == 0x60 {
    return Ok(Iphc)
  }
  if (dispatch & 0xF8) == 0xC0 {
    return Ok(Frag1)
  }
  if (dispatch & 0xF8) == 0xE0 {
    return Ok(Fragn)
  }
  Ok(Unsupported(dispatch))
}

///|
pub fn decode_sixlowpan(bytes : Bytes) -> Result[Ipv6Packet, String] {
  match classify_dispatch(bytes) {
    Err(error) => Err(error)
    Ok(Ipv6) => {
      if bytes.length() < 2 {
        return Err("uncompressed IPv6 dispatch has no packet payload")
      }
      decode_ipv6_packet(bytes.view(start=1).to_owned())
    }
    Ok(Iphc) => decompress_iphc_packet(bytes)
    Ok(Frag1) => Err("fragmented 6LoWPAN payload requires reassembly first")
    Ok(Fragn) => Err("fragmented 6LoWPAN payload requires reassembly first")
    Ok(Unsupported(value)) =>
      Err("unsupported 6LoWPAN dispatch: " + value.to_string())
  }
}
