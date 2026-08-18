///|
test "phy: PHY header encode and decode" {
  let header = PhyHeader::new(64)
  let bytes = header.encode()
  assert_eq(bytes.length(), 6)
  assert_eq(bytes[4], (0xA7).to_byte())
  assert_eq(bytes[5], (64).to_byte())

  let decoded = PhyHeader::decode(bytes).unwrap()
  assert_eq(decoded.frame_length, 64)
}

///|
test "phy: DSSS spreading and demodulation roundtrip" {
  let data = Bytes::from_array([(0xAB).to_byte(), (0xCD).to_byte()])
  let chips = dsss_spread_bytes(data)
  assert_eq(chips.length(), 4)

  let demod = dsss_demodulate_chips(chips)
  assert_eq(demod[0], (0xAB).to_byte())
  assert_eq(demod[1], (0xCD).to_byte())
}

///|
test "phy: channel frequency calculation" {
  let f11 = get_channel_frequency_mhz(11).unwrap()
  assert_eq(f11, 2405.0)

  let f26 = get_channel_frequency_mhz(26).unwrap()
  assert_eq(f26, 2480.0)

  let invalid = get_channel_frequency_mhz(5)
  assert_true(invalid is Err(_))
}
