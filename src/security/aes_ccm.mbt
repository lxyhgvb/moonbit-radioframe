///|
pub(all) enum CcmSecurityLevel {
  None
  Mic32
  Mic64
  Mic128
  Enc
  EncMic32
  EncMic64
  EncMic128
} derive(Eq, Debug)

///|
pub fn get_mic_len_bytes(sec_level : CcmSecurityLevel) -> Int {
  match sec_level {
    None | Enc => 0
    Mic32 | EncMic32 => 4
    Mic64 | EncMic64 => 8
    Mic128 | EncMic128 => 16
  }
}

///|
pub fn is_encryption_enabled(sec_level : CcmSecurityLevel) -> Bool {
  match sec_level {
    Enc | EncMic32 | EncMic64 | EncMic128 => true
    _ => false
  }
}

///|
pub fn aes_ccm_star_encrypt(
  key : Bytes,
  nonce : Bytes,
  header : Bytes,
  payload : Bytes,
  sec_level : CcmSecurityLevel,
) -> (Bytes, Bytes) {
  let key_sched = expand_aes128_key(key)
  let mic_len = get_mic_len_bytes(sec_level)

  // 1. Calculate CBC-MAC (MIC) if mic_len > 0
  let raw_mic = if mic_len > 0 {
    let b0 = Array::make(16, (0).to_byte())

    let adata_bit = if header.length() > 0 { 1 } else { 0 }
    let m_field = (mic_len - 2) / 2
    let l_field = 1 // L - 1 = 2 - 1 = 1 (16-bit payload len counter)

    b0[0] = ((adata_bit << 6) | (m_field << 3) | l_field).to_byte()

    // Copy 13-byte Nonce
    for i = 0; i < 13 && i < nonce.length(); i = i + 1 {
      b0[1 + i] = nonce[i]
    }

    // Payload length in 2 bytes Big-Endian
    let p_len = payload.length()
    b0[14] = ((p_len >> 8) & 0xFF).to_byte()
    b0[15] = (p_len & 0xFF).to_byte()

    let mut x = aes128_encrypt_block(key_sched, Bytes::from_array(b0))

    // Process Associated Data (Header)
    if header.length() > 0 {
      let a_len = header.length()
      let a_buf = Array::new(capacity=a_len + 18)
      a_buf.push(((a_len >> 8) & 0xFF).to_byte())
      a_buf.push((a_len & 0xFF).to_byte())
      for i = 0; i < a_len; i = i + 1 {
        a_buf.push(header[i])
      }
      while a_buf.length() % 16 != 0 {
        a_buf.push((0).to_byte())
      }

      let num_a_blocks = a_buf.length() / 16
      for b = 0; b < num_a_blocks; b = b + 1 {
        let block_buf = Array::make(16, (0).to_byte())
        for i = 0; i < 16; i = i + 1 {
          block_buf[i] = (x[i].to_int() ^ a_buf[b * 16 + i].to_int()).to_byte()
        }
        x = aes128_encrypt_block(key_sched, Bytes::from_array(block_buf))
      }
    }

    // Process Payload
    if payload.length() > 0 {
      let p_buf = Array::new(capacity=payload.length() + 16)
      for i = 0; i < payload.length(); i = i + 1 {
        p_buf.push(payload[i])
      }
      while p_buf.length() % 16 != 0 {
        p_buf.push((0).to_byte())
      }

      let num_p_blocks = p_buf.length() / 16
      for b = 0; b < num_p_blocks; b = b + 1 {
        let block_buf = Array::make(16, (0).to_byte())
        for i = 0; i < 16; i = i + 1 {
          block_buf[i] = (x[i].to_int() ^ p_buf[b * 16 + i].to_int()).to_byte()
        }
        x = aes128_encrypt_block(key_sched, Bytes::from_array(block_buf))
      }
    }

    let mic_arr = Array::make(mic_len, (0).to_byte())
    for i = 0; i < mic_len; i = i + 1 {
      mic_arr[i] = x[i]
    }
    Bytes::from_array(mic_arr)
  } else {
    Bytes::from_array([])
  }

  // 2. Process CTR Encryption
  let encrypt_enabled = is_encryption_enabled(sec_level)

  // Counter block A0
  let a0 = Array::make(16, (0).to_byte())
  a0[0] = (1).to_byte() // L - 1 = 1
  for i = 0; i < 13 && i < nonce.length(); i = i + 1 {
    a0[1 + i] = nonce[i]
  }
  a0[14] = (0).to_byte()
  a0[15] = (0).to_byte()

  let s0 = aes128_encrypt_block(key_sched, Bytes::from_array(a0))

  // Encrypt MIC tag with S0
  let final_mic = if mic_len > 0 {
    let encrypted_mic = Array::make(mic_len, (0).to_byte())
    for i = 0; i < mic_len; i = i + 1 {
      encrypted_mic[i] = (raw_mic[i].to_int() ^ s0[i].to_int()).to_byte()
    }
    Bytes::from_array(encrypted_mic)
  } else {
    Bytes::from_array([])
  }

  // Encrypt Payload using A1, A2...
  let final_payload = if encrypt_enabled && payload.length() > 0 {
    let out_p = Array::make(payload.length(), (0).to_byte())
    let num_blocks = (payload.length() + 15) / 16

    for b = 1; b <= num_blocks; b = b + 1 {
      let ai = Array::make(16, (0).to_byte())
      ai[0] = (1).to_byte()
      for i = 0; i < 13 && i < nonce.length(); i = i + 1 {
        ai[1 + i] = nonce[i]
      }
      ai[14] = ((b >> 8) & 0xFF).to_byte()
      ai[15] = (b & 0xFF).to_byte()

      let si = aes128_encrypt_block(key_sched, Bytes::from_array(ai))
      let start = (b - 1) * 16
      let end = if start + 16 < payload.length() {
        start + 16
      } else {
        payload.length()
      }

      for i = start; i < end; i = i + 1 {
        let offset = i - start
        out_p[i] = (payload[i].to_int() ^ si[offset].to_int()).to_byte()
      }
    }
    Bytes::from_array(out_p)
  } else {
    payload
  }

  (final_payload, final_mic)
}

///|
pub fn aes_ccm_star_decrypt(
  key : Bytes,
  nonce : Bytes,
  header : Bytes,
  ciphertext : Bytes,
  mic_tag : Bytes,
  sec_level : CcmSecurityLevel,
) -> Result[Bytes, String] {
  let encrypt_enabled = is_encryption_enabled(sec_level)
  let mic_len = get_mic_len_bytes(sec_level)

  if mic_tag.length() != mic_len {
    return Err("MIC tag length mismatch")
  }

  // 1. Decrypt Payload if encryption was enabled
  let plaintext = if encrypt_enabled && ciphertext.length() > 0 {
    let key_sched = expand_aes128_key(key)
    let out_p = Array::make(ciphertext.length(), (0).to_byte())
    let num_blocks = (ciphertext.length() + 15) / 16

    for b = 1; b <= num_blocks; b = b + 1 {
      let ai = Array::make(16, (0).to_byte())
      ai[0] = (1).to_byte()
      for i = 0; i < 13 && i < nonce.length(); i = i + 1 {
        ai[1 + i] = nonce[i]
      }
      ai[14] = ((b >> 8) & 0xFF).to_byte()
      ai[15] = (b & 0xFF).to_byte()

      let si = aes128_encrypt_block(key_sched, Bytes::from_array(ai))
      let start = (b - 1) * 16
      let end = if start + 16 < ciphertext.length() {
        start + 16
      } else {
        ciphertext.length()
      }

      for i = start; i < end; i = i + 1 {
        let offset = i - start
        out_p[i] = (ciphertext[i].to_int() ^ si[offset].to_int()).to_byte()
      }
    }
    Bytes::from_array(out_p)
  } else {
    ciphertext
  }

  // 2. Re-encrypt plaintext to compute expected MIC tag
  let (_, expected_mic) = aes_ccm_star_encrypt(
    key, nonce, header, plaintext, sec_level,
  )

  // 3. Verify MIC tag matching
  for i = 0; i < mic_len; i = i + 1 {
    if mic_tag[i] != expected_mic[i] {
      return Err("AES-CCM* MIC authentication failure")
    }
  }

  Ok(plaintext)
}

///|
pub fn calculate_mic32(key : Bytes, nonce : Bytes, data : Bytes) -> UInt {
  let (_, mic) = aes_ccm_star_encrypt(
    key,
    nonce,
    Bytes::from_array([]),
    data,
    Mic32,
  )
  if mic.length() >= 4 {
    let b0 = mic[0].to_int().reinterpret_as_uint()
    let b1 = mic[1].to_int().reinterpret_as_uint()
    let b2 = mic[2].to_int().reinterpret_as_uint()
    let b3 = mic[3].to_int().reinterpret_as_uint()
    b0 | (b1 << 8) | (b2 << 16) | (b3 << 24)
  } else {
    0U
  }
}

///|
pub fn encrypt_payload_ctr(
  key : Bytes,
  frame_counter : UInt,
  payload : Bytes,
) -> Bytes {
  let nonce = Array::make(13, (0).to_byte())
  nonce[9] = (frame_counter & 0xFFU).reinterpret_as_int().to_byte()
  nonce[10] = ((frame_counter >> 8) & 0xFFU).reinterpret_as_int().to_byte()
  nonce[11] = ((frame_counter >> 16) & 0xFFU).reinterpret_as_int().to_byte()
  nonce[12] = ((frame_counter >> 24) & 0xFFU).reinterpret_as_int().to_byte()

  let (ct, _) = aes_ccm_star_encrypt(
    key,
    Bytes::from_array(nonce),
    Bytes::from_array([]),
    payload,
    Enc,
  )
  ct
}
