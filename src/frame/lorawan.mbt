///|
pub(all) enum LoRaMacMsgType {
  JoinRequest
  JoinAccept
  UnconfirmedDataUp
  UnconfirmedDataDown
  ConfirmedDataUp
  ConfirmedDataDown
  Proprietary
} derive(Eq, Debug)

///|
pub fn LoRaMacMsgType::to_int(self : LoRaMacMsgType) -> Int {
  match self {
    JoinRequest => 0
    JoinAccept => 1
    UnconfirmedDataUp => 2
    UnconfirmedDataDown => 3
    ConfirmedDataUp => 4
    ConfirmedDataDown => 5
    Proprietary => 7
  }
}

///|
pub fn LoRaMacMsgType::from_int(val : Int) -> LoRaMacMsgType {
  match (val >> 5) & 0x7 {
    0 => JoinRequest
    1 => JoinAccept
    2 => UnconfirmedDataUp
    3 => UnconfirmedDataDown
    4 => ConfirmedDataUp
    5 => ConfirmedDataDown
    _ => Proprietary
  }
}

///|
pub(all) struct LoRaMacHeader {
  msg_type : LoRaMacMsgType
  major_version : Int // 2 bits (0 for LoRaWAN R1)
} derive(Eq, Debug)

///|
pub fn LoRaMacHeader::new(
  msg_type : LoRaMacMsgType,
  major_version? : Int = 0,
) -> LoRaMacHeader {
  { msg_type, major_version }
}

///|
pub fn LoRaMacHeader::to_byte(self : LoRaMacHeader) -> Byte {
  let mtype_bits = self.msg_type.to_int() << 5
  let ver_bits = self.major_version & 0x3
  (mtype_bits | ver_bits).to_byte()
}

///|
pub fn LoRaMacHeader::from_byte(b : Byte) -> LoRaMacHeader {
  let val = b.to_int()
  let msg_type = LoRaMacMsgType::from_int(val)
  let major_version = val & 0x3
  { msg_type, major_version }
}

///|
pub(all) struct LoRaDataFrame {
  mhdr : LoRaMacHeader
  dev_addr : UInt
  fctrl : Int
  fcnt : Int
  fport : Int
  payload : Bytes
  mic : UInt
} derive(Eq, Debug)

///|
pub fn LoRaDataFrame::encode(self : LoRaDataFrame) -> Bytes {
  let arr = Array::new(capacity=16 + self.payload.length())
  arr.push(self.mhdr.to_byte())

  // DevAddr Little Endian 4 bytes
  arr.push((self.dev_addr & 0xFFU).to_byte())
  arr.push(((self.dev_addr >> 8) & 0xFFU).to_byte())
  arr.push(((self.dev_addr >> 16) & 0xFFU).to_byte())
  arr.push(((self.dev_addr >> 24) & 0xFFU).to_byte())

  arr.push(self.fctrl.to_byte())

  // FCnt 2 bytes
  arr.push((self.fcnt & 0xFF).to_byte())
  arr.push(((self.fcnt >> 8) & 0xFF).to_byte())

  arr.push(self.fport.to_byte())

  for i = 0; i < self.payload.length(); i = i + 1 {
    arr.push(self.payload[i])
  }

  // MIC 4 bytes
  arr.push((self.mic & 0xFFU).to_byte())
  arr.push(((self.mic >> 8) & 0xFFU).to_byte())
  arr.push(((self.mic >> 16) & 0xFFU).to_byte())
  arr.push(((self.mic >> 24) & 0xFFU).to_byte())

  Bytes::from_array(arr)
}
