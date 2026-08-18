///|
pub(all) struct SecurityControlField {
  security_level : CcmSecurityLevel
  key_id_mode : Int
} derive(Eq, Debug)

///|
pub fn SecurityControlField::to_byte(self : SecurityControlField) -> Byte {
  let sec_bits = match self.security_level {
    None => 0
    Mic32 => 1
    Mic64 => 2
    Mic128 => 3
    Enc => 4
    EncMic32 => 5
    EncMic64 => 6
    EncMic128 => 7
  }
  let key_bits = (self.key_id_mode & 0x3) << 3
  (sec_bits | key_bits).to_byte()
}

///|
pub fn SecurityControlField::from_byte(b : Byte) -> SecurityControlField {
  let val = b.to_int()
  let sec_level = match val & 0x7 {
    1 => Mic32
    2 => Mic64
    3 => Mic128
    4 => Enc
    5 => EncMic32
    6 => EncMic64
    7 => EncMic128
    _ => None
  }
  let key_mode = (val >> 3) & 0x3
  { security_level: sec_level, key_id_mode: key_mode }
}
