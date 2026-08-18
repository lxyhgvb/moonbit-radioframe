///|
pub(all) struct RplDioMessage {
  rpl_instance_id : Int
  version : Int
  rank : Int // 16-bit DODAG Rank
  grounded : Bool
  mode_of_operation : Int // 3 bits
  preference : Int // 3 bits
  dodag_id : Bytes // 16 bytes IPv6 address
} derive(Eq, Debug)

///|
pub fn RplDioMessage::new(
  rpl_instance_id? : Int = 1,
  version? : Int = 0,
  rank? : Int = 256,
  grounded? : Bool = true,
  mode_of_operation? : Int = 1,
  preference? : Int = 0,
  dodag_id? : Bytes = Bytes::from_array(Array::make(16, (0).to_byte())),
) -> RplDioMessage {
  {
    rpl_instance_id,
    version,
    rank,
    grounded,
    mode_of_operation,
    preference,
    dodag_id,
  }
}

///|
pub fn RplDioMessage::encode(self : RplDioMessage) -> Bytes {
  let arr = Array::make(24, (0).to_byte())
  arr[0] = (self.rpl_instance_id & 0xFF).to_byte()
  arr[1] = (self.version & 0xFF).to_byte()
  arr[2] = ((self.rank >> 8) & 0xFF).to_byte()
  arr[3] = (self.rank & 0xFF).to_byte()

  let g_bit = if self.grounded { 1 } else { 0 }
  let mop_bits = (self.mode_of_operation & 0x7) << 3
  let pref_bits = self.preference & 0x7
  arr[4] = ((g_bit << 7) | mop_bits | pref_bits).to_byte()

  for i = 0; i < 16 && i < self.dodag_id.length(); i = i + 1 {
    arr[8 + i] = self.dodag_id[i]
  }

  Bytes::from_array(arr)
}

///|
pub fn RplDioMessage::decode(bytes : Bytes) -> Result[RplDioMessage, String] {
  if bytes.length() < 24 {
    return Err("RPL DIO message requires 24 bytes")
  }
  let rpl_instance_id = bytes[0].to_int()
  let version = bytes[1].to_int()
  let rank = (bytes[2].to_int() << 8) | bytes[3].to_int()

  let b4 = bytes[4].to_int()
  let grounded = ((b4 >> 7) & 1) != 0
  let mode_of_operation = (b4 >> 3) & 0x7
  let preference = b4 & 0x7

  let dodag_arr = Array::make(16, (0).to_byte())
  for i = 0; i < 16; i = i + 1 {
    dodag_arr[i] = bytes[8 + i]
  }

  Ok({
    rpl_instance_id,
    version,
    rank,
    grounded,
    mode_of_operation,
    preference,
    dodag_id: Bytes::from_array(dodag_arr),
  })
}
