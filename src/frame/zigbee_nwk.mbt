///|
pub(all) enum ZigbeeNwkFrameType {
  DataFrame
  CommandFrame
  InterPanFrame
} derive(Eq, Debug)

///|
pub(all) struct ZigbeeNwkHeader {
  frame_type : ZigbeeNwkFrameType
  protocol_version : Int
  discover_route : Int
  security_enabled : Bool
  source_route_present : Bool
  dest_address : UInt
  src_address : UInt
  radius : Int
  seq_num : Int
} derive(Eq, Debug)

///|
pub fn ZigbeeNwkHeader::new(
  dest_address : UInt,
  src_address : UInt,
  seq_num : Int,
  radius? : Int = 10,
) -> ZigbeeNwkHeader {
  {
    frame_type: DataFrame,
    protocol_version: 2,
    discover_route: 1,
    security_enabled: false,
    source_route_present: false,
    dest_address,
    src_address,
    radius,
    seq_num,
  }
}

///|
pub fn ZigbeeNwkHeader::encode(self : ZigbeeNwkHeader) -> Bytes {
  let ftype_bits = match self.frame_type {
    DataFrame => 0
    CommandFrame => 1
    InterPanFrame => 3
  }
  let ver_bits = (self.protocol_version & 0xF) << 2
  let disc_bits = (self.discover_route & 0x3) << 6

  let byte0 = ftype_bits | ver_bits | disc_bits
  let sec_bit = if self.security_enabled { 1 } else { 0 }
  let sr_bit = if self.source_route_present { 1 } else { 0 }
  let byte1 = sec_bit | (sr_bit << 5)

  let arr = Array::make(8, (0).to_byte())
  arr[0] = byte0.to_byte()
  arr[1] = byte1.to_byte()

  // Dest Addr Little Endian
  arr[2] = (self.dest_address & 0xFFU).to_byte()
  arr[3] = ((self.dest_address >> 8) & 0xFFU).to_byte()

  // Src Addr Little Endian
  arr[4] = (self.src_address & 0xFFU).to_byte()
  arr[5] = ((self.src_address >> 8) & 0xFFU).to_byte()

  arr[6] = (self.radius & 0xFF).to_byte()
  arr[7] = (self.seq_num & 0xFF).to_byte()

  Bytes::from_array(arr)
}
