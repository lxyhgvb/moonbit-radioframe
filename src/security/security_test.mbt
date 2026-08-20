///|
test "security: NIST SP 800-38A standard AES-128 block cipher test vector" {
  let key = Bytes::from_array([
    (0x00).to_byte(),
    (0x01).to_byte(),
    (0x02).to_byte(),
    (0x03).to_byte(),
    (0x04).to_byte(),
    (0x05).to_byte(),
    (0x06).to_byte(),
    (0x07).to_byte(),
    (0x08).to_byte(),
    (0x09).to_byte(),
    (0x0a).to_byte(),
    (0x0b).to_byte(),
    (0x0c).to_byte(),
    (0x0d).to_byte(),
    (0x0e).to_byte(),
    (0x0f).to_byte(),
  ])
  let plaintext = Bytes::from_array([
    (0x00).to_byte(),
    (0x11).to_byte(),
    (0x22).to_byte(),
    (0x33).to_byte(),
    (0x44).to_byte(),
    (0x55).to_byte(),
    (0x66).to_byte(),
    (0x77).to_byte(),
    (0x88).to_byte(),
    (0x99).to_byte(),
    (0xaa).to_byte(),
    (0xbb).to_byte(),
    (0xcc).to_byte(),
    (0xdd).to_byte(),
    (0xee).to_byte(),
    (0xff).to_byte(),
  ])

  let key_sched = expand_aes128_key(key)
  let ciphertext = aes128_encrypt_block(key_sched, plaintext)

  // Expected NIST SP 800-38A result: 69c4e0d86a7b0430d8cdb78070b4c55a
  assert_eq(ciphertext[0], (0x69).to_byte())
  assert_eq(ciphertext[1], (0xc4).to_byte())
  assert_eq(ciphertext[2], (0xe0).to_byte())
  assert_eq(ciphertext[3], (0xd8).to_byte())
  assert_eq(ciphertext[4], (0x6a).to_byte())
  assert_eq(ciphertext[5], (0x7b).to_byte())
  assert_eq(ciphertext[6], (0x04).to_byte())
  assert_eq(ciphertext[7], (0x30).to_byte())
  assert_eq(ciphertext[8], (0xd8).to_byte())
  assert_eq(ciphertext[9], (0xcd).to_byte())
  assert_eq(ciphertext[10], (0xb7).to_byte())
  assert_eq(ciphertext[11], (0x80).to_byte())
  assert_eq(ciphertext[12], (0x70).to_byte())
  assert_eq(ciphertext[13], (0xb4).to_byte())
  assert_eq(ciphertext[14], (0xc5).to_byte())
  assert_eq(ciphertext[15], (0x5a).to_byte())
}

///|
test "security: IEEE 802.15.4 AES-CCM* encryption, MIC calculation and decryption roundtrip" {
  let key = Bytes::from_array([
    (0xC0).to_byte(),
    (0xC1).to_byte(),
    (0xC2).to_byte(),
    (0xC3).to_byte(),
    (0xC4).to_byte(),
    (0xC5).to_byte(),
    (0xC6).to_byte(),
    (0xC7).to_byte(),
    (0xC8).to_byte(),
    (0xC9).to_byte(),
    (0xCA).to_byte(),
    (0xCB).to_byte(),
    (0xCC).to_byte(),
    (0xCD).to_byte(),
    (0xCE).to_byte(),
    (0xCF).to_byte(),
  ])
  let nonce = Bytes::from_array([
    (0x01).to_byte(),
    (0x02).to_byte(),
    (0x03).to_byte(),
    (0x04).to_byte(),
    (0x05).to_byte(),
    (0x06).to_byte(),
    (0x07).to_byte(),
    (0x08).to_byte(),
    (0x09).to_byte(),
    (0x0A).to_byte(),
    (0x0B).to_byte(),
    (0x0C).to_byte(),
    (0x0D).to_byte(),
  ])
  let header = Bytes::from_array([
    (0x01).to_byte(),
    (0x02).to_byte(),
    (0x03).to_byte(),
  ])
  let payload = Bytes::from_array([
    (0x48).to_byte(),
    (0x65).to_byte(),
    (0x6C).to_byte(),
    (0x6C).to_byte(),
    (0x6F).to_byte(),
  ]) // "Hello"

  let (ciphertext, mic) = aes_ccm_star_encrypt(
    key,
    nonce,
    header,
    payload,
    EncMic32,
  )
  assert_eq(mic.length(), 4)
  assert_eq(ciphertext.length(), 5)
  assert_true(ciphertext[0] != payload[0]) // Verify ciphertext is encrypted

  let decrypted_res = aes_ccm_star_decrypt(
    key,
    nonce,
    header,
    ciphertext,
    mic,
    EncMic32,
  )
  assert_true(decrypted_res is Ok(_))
  let decrypted_payload = decrypted_res.unwrap()
  assert_eq(decrypted_payload[0], (0x48).to_byte())
  assert_eq(decrypted_payload[1], (0x65).to_byte())
  assert_eq(decrypted_payload[4], (0x6F).to_byte())
}

///|
test "security: AES-CCM* MIC tamper detection failure" {
  let key = Bytes::from_array(Array::make(16, (0x01).to_byte()))
  let nonce = Bytes::from_array(Array::make(13, (0x02).to_byte()))
  let header = Bytes::from_array([(0xFF).to_byte()])
  let payload = Bytes::from_array([(0x11).to_byte(), (0x22).to_byte()])

  let (ciphertext, mic) = aes_ccm_star_encrypt(
    key,
    nonce,
    header,
    payload,
    EncMic32,
  )
  let corrupted_mic = Bytes::from_array([
    (mic[0].to_int() ^ 0xFF).to_byte(),
    mic[1],
    mic[2],
    mic[3],
  ])

  let decrypt_result = aes_ccm_star_decrypt(
    key,
    nonce,
    header,
    ciphertext,
    corrupted_mic,
    EncMic32,
  )
  assert_true(decrypt_result is Err(_))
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
