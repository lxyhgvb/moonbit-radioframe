///|
pub(all) struct PhyHeader {
  preamble_bytes : Bytes // 4 bytes of 0x00
  sfd : Byte // Start-of-Frame Delimiter: 0xA7
  frame_length : Int // 7-bit PSDU length (0-127)
} derive(Eq, Debug)

///|
pub fn PhyHeader::new(frame_length : Int) -> PhyHeader {
  let preamble = Bytes::from_array([
    (0x00).to_byte(),
    (0x00).to_byte(),
    (0x00).to_byte(),
    (0x00).to_byte(),
  ])
  { preamble_bytes: preamble, sfd: (0xA7).to_byte(), frame_length }
}

///|
pub fn PhyHeader::encode(self : PhyHeader) -> Bytes {
  let arr = Array::make(6, (0).to_byte())
  arr[0] = self.preamble_bytes[0]
  arr[1] = self.preamble_bytes[1]
  arr[2] = self.preamble_bytes[2]
  arr[3] = self.preamble_bytes[3]
  arr[4] = self.sfd
  arr[5] = (self.frame_length & 0x7F).to_byte()
  Bytes::from_array(arr)
}

///|
pub fn PhyHeader::decode(bytes : Bytes) -> Result[PhyHeader, String] {
  if bytes.length() < 6 {
    return Err("PHY header requires 6 bytes")
  }
  if bytes[4] != (0xA7).to_byte() {
    return Err("Invalid SFD delimiter")
  }
  let len = bytes[5].to_int() & 0x7F
  let preamble = Bytes::from_array([bytes[0], bytes[1], bytes[2], bytes[3]])
  Ok({ preamble_bytes: preamble, sfd: bytes[4], frame_length: len })
}
