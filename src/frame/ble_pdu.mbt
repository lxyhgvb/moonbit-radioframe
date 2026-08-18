///|
pub(all) enum BleAdvPduType {
  AdvInd
  AdvDirectInd
  AdvNonConnInd
  ScanReq
  ScanRsp
  ConnectInd
  AdvScanInd
} derive(Eq, Debug)

///|
pub fn BleAdvPduType::to_int(self : BleAdvPduType) -> Int {
  match self {
    AdvInd => 0
    AdvDirectInd => 1
    AdvNonConnInd => 2
    ScanReq => 3
    ScanRsp => 4
    ConnectInd => 5
    AdvScanInd => 6
  }
}

///|
pub fn BleAdvPduType::from_int(val : Int) -> BleAdvPduType {
  match val & 0xF {
    0 => AdvInd
    1 => AdvDirectInd
    2 => AdvNonConnInd
    3 => ScanReq
    4 => ScanRsp
    5 => ConnectInd
    6 => AdvScanInd
    _ => AdvInd
  }
}

///|
pub(all) struct BleAdvHeader {
  pdu_type : BleAdvPduType
  tx_add : Bool
  rx_add : Bool
  channel_map : Int
  length : Int
} derive(Eq, Debug)

///|
pub fn BleAdvHeader::new(
  pdu_type : BleAdvPduType,
  length : Int,
  tx_add? : Bool = false,
  rx_add? : Bool = false,
  channel_map? : Int = 37,
) -> BleAdvHeader {
  { pdu_type, tx_add, rx_add, channel_map, length }
}

///|
pub fn BleAdvHeader::encode(self : BleAdvHeader) -> Bytes {
  let pdu_type_bits = self.pdu_type.to_int()
  let tx_bit = if self.tx_add { 1 } else { 0 }
  let rx_bit = if self.rx_add { 1 } else { 0 }
  let byte0 = (pdu_type_bits & 0xF) | (tx_bit << 6) | (rx_bit << 7)
  let byte1 = self.length & 0x3F

  Bytes::from_array([byte0.to_byte(), byte1.to_byte()])
}

///|
pub fn BleAdvHeader::decode(bytes : Bytes) -> Result[BleAdvHeader, String] {
  if bytes.length() < 2 {
    return Err("BLE header requires 2 bytes")
  }
  let b0 = bytes[0].to_int()
  let b1 = bytes[1].to_int()

  let pdu_type = BleAdvPduType::from_int(b0 & 0xF)
  let tx_add = ((b0 >> 6) & 1) != 0
  let rx_add = ((b0 >> 7) & 1) != 0
  let length = b1 & 0x3F

  Ok({ pdu_type, tx_add, rx_add, channel_map: 37, length })
}
