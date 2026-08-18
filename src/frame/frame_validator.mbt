///|
pub(all) enum FrameValidationError {
  PayloadExceedsMtu(Int) // 127 - 2 (FCS) - MHR
  InvalidAddressingMode
  ReservedFrameType
  InvalidSecurityLevel
} derive(Eq, Debug)

///|
pub fn validate_mac_frame_structure(
  frame : MacFrame,
) -> Result[Unit, FrameValidationError] {
  match frame.header.fcf.frame_type {
    Reserved(_) => return Err(ReservedFrameType)
    _ => ()
  }

  if frame.header.fcf.dest_addr_mode == None &&
    frame.header.fcf.src_addr_mode == None {
    if frame.header.fcf.frame_type != Ack {
      return Err(InvalidAddressingMode)
    }
  }

  let payload_len = frame.payload.length()
  if payload_len > 118 {
    return Err(PayloadExceedsMtu(payload_len))
  }

  Ok(())
}
