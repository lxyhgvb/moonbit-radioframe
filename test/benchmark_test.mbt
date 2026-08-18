///|
test "benchmark: 1000 iteration bitstream write and read performance" {
  let writer = @bitstream.BitWriter::new(capacity=1024, order=MsbFirst)
  for i = 0; i < 1000; i = i + 1 {
    let _ = writer.write_u32(0xABCDU, 16)
    let _ = writer.write_bit(true)
  }
  writer.align_to_byte()
  let bytes = writer.to_bytes()
  assert_true(bytes.length() > 2000)

  let reader = @bitstream.BitReader::new(bytes, order=MsbFirst)
  for i = 0; i < 1000; i = i + 1 {
    let val = reader.read_u32(16).unwrap()
    assert_eq(val, 0xABCDU)
    let bit = reader.read_bit().unwrap()
    assert_eq(bit, true)
  }
}

///|
test "benchmark: 1000 frame CRC16 FCS calculations" {
  let mut sum : UInt = 0U
  for i = 0; i < 1000; i = i + 1 {
    let sample = Bytes::from_array([
      (i & 0xFF).to_byte(),
      (0x02).to_byte(),
      (0x03).to_byte(),
      (0x04).to_byte(),
    ])
    sum = sum + @integrity.CRC16::compute_ieee802154_fcs(sample)
  }
  assert_true(sum > 0U)
}
