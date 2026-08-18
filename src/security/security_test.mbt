///|
test "security: MIC32 and CTR encryption roundtrip" {
  let key = Bytes::from_array([
    (0x01).to_byte(),
    (0x02).to_byte(),
    (0x03).to_byte(),
    (0x04).to_byte(),
  ])
  let nonce = Bytes::from_array([(0xAA).to_byte(), (0xBB).to_byte()])
  let payload = Bytes::from_array([(0x48).to_byte(), (0x69).to_byte()])

  let mic = calculate_mic32(key, nonce, payload)
  assert_true(mic > 0U)

  let encrypted = encrypt_payload_ctr(key, 10U, payload)
  let decrypted = encrypt_payload_ctr(key, 10U, encrypted)
  assert_eq(decrypted[0], (0x48).to_byte())
  assert_eq(decrypted[1], (0x69).to_byte())
}

///|
test "security: replay attack protection window" {
  let sec_mgr = SecurityManager::new()
  sec_mgr.add_key(1, Bytes::from_array([(0xFF).to_byte()]))
  assert_true(sec_mgr.get_key(1) is Some(_))

  assert_true(sec_mgr.validate_frame_counter(10U, 100U))
  assert_true(sec_mgr.validate_frame_counter(10U, 101U))
  assert_false(sec_mgr.validate_frame_counter(10U, 100U)) // Old frame counter rejected
}
