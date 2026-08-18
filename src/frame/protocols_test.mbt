///|
test "frame: BLE advertising PDU header encoding and decoding" {
  let ble_hdr = BleAdvHeader::new(AdvInd, 24, tx_add=true, rx_add=false)
  let bytes = ble_hdr.encode()
  assert_eq(bytes.length(), 2)

  let decoded = BleAdvHeader::decode(bytes).unwrap()
  assert_eq(decoded.pdu_type, AdvInd)
  assert_eq(decoded.tx_add, true)
  assert_eq(decoded.length, 24)
}

///|
test "frame: LoRaWAN frame header and data frame serialization" {
  let mhdr = LoRaMacHeader::new(UnconfirmedDataUp)
  let b = mhdr.to_byte()
  let decoded_mhdr = LoRaMacHeader::from_byte(b)
  assert_eq(decoded_mhdr.msg_type, UnconfirmedDataUp)

  let payload = Bytes::from_array([(0x01).to_byte(), (0x02).to_byte()])
  let data_frame : LoRaDataFrame = {
    mhdr,
    dev_addr: 0x01020304U,
    fctrl: 0x80,
    fcnt: 5,
    fport: 1,
    payload,
    mic: 0x11223344U,
  }
  let encoded = data_frame.encode()
  assert_true(encoded.length() > 10)
}

///|
test "frame: Zigbee NWK header encoding" {
  let nwk_hdr = ZigbeeNwkHeader::new(0x0001U, 0x0002U, 15)
  let bytes = nwk_hdr.encode()
  assert_eq(bytes.length(), 8)
}
