///|
let sbox : Array[Int] = [
  0x63, 0x7c, 0x77, 0x7b, 0xf2, 0x6b, 0x6f, 0xc5, 0x30, 0x01, 0x67, 0x2b, 0xfe, 0xd7,
  0xab, 0x76, 0xca, 0x82, 0xc9, 0x7d, 0xfa, 0x59, 0x47, 0xf0, 0xad, 0xd4, 0xa2, 0xaf,
  0x9c, 0xa4, 0x72, 0xc0, 0xb7, 0xfd, 0x93, 0x26, 0x36, 0x3f, 0xf7, 0xcc, 0x34, 0xa5,
  0xe5, 0xf1, 0x71, 0xd8, 0x31, 0x15, 0x04, 0xc7, 0x23, 0xc3, 0x18, 0x96, 0x05, 0x9a,
  0x07, 0x12, 0x80, 0xe2, 0xeb, 0x27, 0xb2, 0x75, 0x09, 0x83, 0x2c, 0x1a, 0x1b, 0x6e,
  0x5a, 0xa0, 0x52, 0x3b, 0xd6, 0xb3, 0x29, 0xe3, 0x2f, 0x84, 0x53, 0xd1, 0x00, 0xed,
  0x20, 0xfc, 0xb1, 0x5b, 0x6a, 0xcb, 0xbe, 0x39, 0x4a, 0x4c, 0x58, 0xcf, 0xd0, 0xef,
  0xaa, 0xfb, 0x43, 0x4d, 0x33, 0x85, 0x45, 0xf9, 0x02, 0x7f, 0x50, 0x3c, 0x9f, 0xa8,
  0x51, 0xa3, 0x40, 0x8f, 0x92, 0x9d, 0x38, 0xf5, 0xbc, 0xb6, 0xda, 0x21, 0x10, 0xff,
  0xf3, 0xd2, 0xcd, 0x0c, 0x13, 0xec, 0x5f, 0x97, 0x44, 0x17, 0xc4, 0xa7, 0x7e, 0x3d,
  0x64, 0x5d, 0x19, 0x73, 0x60, 0x81, 0x4f, 0xdc, 0x22, 0x2a, 0x90, 0x88, 0x46, 0xee,
  0xb8, 0x14, 0xde, 0x5e, 0x0b, 0xdb, 0xe0, 0x32, 0x3a, 0x0a, 0x49, 0x06, 0x24, 0x5c,
  0xc2, 0xd3, 0xac, 0x62, 0x91, 0x95, 0xe4, 0x79, 0xe7, 0xc8, 0x37, 0x6d, 0x8d, 0xd5,
  0x4e, 0xa9, 0x6c, 0x56, 0xf4, 0xea, 0x65, 0x7a, 0xae, 0x08, 0xba, 0x78, 0x25, 0x2e,
  0x1c, 0xa6, 0xb4, 0xc6, 0xe8, 0xdd, 0x74, 0x1f, 0x4b, 0xbd, 0x8b, 0x8a, 0x70, 0x3e,
  0xb5, 0x66, 0x48, 0x03, 0xf6, 0x0e, 0x61, 0x35, 0x57, 0xb9, 0x86, 0xc1, 0x1d, 0x9e,
  0xe1, 0xf8, 0x98, 0x11, 0x69, 0xd9, 0x8e, 0x94, 0x9b, 0x1e, 0x87, 0xe9, 0xce, 0x55,
  0x28, 0xdf, 0x8c, 0xa1, 0x89, 0x0d, 0xbf, 0xe6, 0x42, 0x68, 0x41, 0x99, 0x2d, 0x0f,
  0xb0, 0x54, 0xbb, 0x16,
]

///|
let rcon : Array[Int] = [
  0x00, 0x01, 0x02, 0x04, 0x08, 0x10, 0x20, 0x40, 0x80, 0x1b, 0x36,
]

///|
fn gmul(a_in : Int, b_in : Int) -> Int {
  let mut a = a_in
  let mut b = b_in
  let mut p = 0
  for counter = 0; counter < 8; counter = counter + 1 {
    if (b & 1) != 0 {
      p = p ^ a
    }
    let hi_bit_set = (a & 0x80) != 0
    a = (a << 1) & 0xFF
    if hi_bit_set {
      a = a ^ 0x1b
    }
    b = b >> 1
  }
  p & 0xFF
}

///|
pub(all) struct Aes128KeySchedule {
  round_keys : Array[Bytes] // 11 round keys of 16 bytes each
} derive(Eq, Debug)

///|
pub fn expand_aes128_key(key : Bytes) -> Aes128KeySchedule {
  let key_bytes = Array::make(176, 0)
  let k_len = if key.length() >= 16 { 16 } else { key.length() }

  for i = 0; i < k_len; i = i + 1 {
    key_bytes[i] = key[i].to_int()
  }

  let mut bytes_generated = 16
  let mut rcon_iteration = 1

  let temp = Array::make(4, 0)

  while bytes_generated < 176 {
    for i = 0; i < 4; i = i + 1 {
      temp[i] = key_bytes[bytes_generated - 4 + i]
    }

    if bytes_generated % 16 == 0 {
      // RotWord
      let k0 = temp[0]
      temp[0] = temp[1]
      temp[1] = temp[2]
      temp[2] = temp[3]
      temp[3] = k0

      // SubWord
      temp[0] = sbox[temp[0]]
      temp[1] = sbox[temp[1]]
      temp[2] = sbox[temp[2]]
      temp[3] = sbox[temp[3]]

      // Rcon
      temp[0] = temp[0] ^ rcon[rcon_iteration]
      rcon_iteration = rcon_iteration + 1
    }

    for i = 0; i < 4; i = i + 1 {
      key_bytes[bytes_generated] = key_bytes[bytes_generated - 16] ^ temp[i]
      bytes_generated = bytes_generated + 1
    }
  }

  let keys = Array::new(capacity=11)
  for r = 0; r < 11; r = r + 1 {
    let rk = Array::make(16, (0).to_byte())
    for i = 0; i < 16; i = i + 1 {
      rk[i] = key_bytes[r * 16 + i].to_byte()
    }
    keys.push(Bytes::from_array(rk))
  }

  { round_keys: keys }
}

///|
pub fn aes128_encrypt_block(
  key_schedule : Aes128KeySchedule,
  block : Bytes,
) -> Bytes {
  let state = Array::make(16, 0)
  for i = 0; i < 16 && i < block.length(); i = i + 1 {
    state[i] = block[i].to_int()
  }

  let r0_key = key_schedule.round_keys[0]
  for i = 0; i < 16; i = i + 1 {
    state[i] = state[i] ^ r0_key[i].to_int()
  }

  for r = 1; r < 10; r = r + 1 {
    // SubBytes
    for i = 0; i < 16; i = i + 1 {
      state[i] = sbox[state[i]]
    }

    // ShiftRows (state is column-major: state[row + 4*col])
    // Row 0: no shift
    // Row 1: left shift 1
    let t1 = state[1]
    state[1] = state[5]
    state[5] = state[9]
    state[9] = state[13]
    state[13] = t1

    // Row 2: left shift 2
    let t2_0 = state[2]
    let t2_1 = state[6]
    state[2] = state[10]
    state[6] = state[14]
    state[10] = t2_0
    state[14] = t2_1

    // Row 3: left shift 3
    let t3 = state[15]
    state[15] = state[11]
    state[11] = state[7]
    state[7] = state[3]
    state[3] = t3

    // MixColumns
    for c = 0; c < 4; c = c + 1 {
      let idx = c * 4
      let s0 = state[idx]
      let s1 = state[idx + 1]
      let s2 = state[idx + 2]
      let s3 = state[idx + 3]

      state[idx] = gmul(s0, 2) ^ gmul(s1, 3) ^ s2 ^ s3
      state[idx + 1] = s0 ^ gmul(s1, 2) ^ gmul(s2, 3) ^ s3
      state[idx + 2] = s0 ^ s1 ^ gmul(s2, 2) ^ gmul(s3, 3)
      state[idx + 3] = gmul(s0, 3) ^ s1 ^ s2 ^ gmul(s3, 2)
    }

    // AddRoundKey
    let r_key = key_schedule.round_keys[r]
    for i = 0; i < 16; i = i + 1 {
      state[i] = state[i] ^ r_key[i].to_int()
    }
  }

  // Final Round 10 (without MixColumns)
  for i = 0; i < 16; i = i + 1 {
    state[i] = sbox[state[i]]
  }

  // ShiftRows
  let t1 = state[1]
  state[1] = state[5]
  state[5] = state[9]
  state[9] = state[13]
  state[13] = t1

  let t2_0 = state[2]
  let t2_1 = state[6]
  state[2] = state[10]
  state[6] = state[14]
  state[10] = t2_0
  state[14] = t2_1

  let t3 = state[15]
  state[15] = state[11]
  state[11] = state[7]
  state[7] = state[3]
  state[3] = t3

  // AddRoundKey 10
  let r10_key = key_schedule.round_keys[10]
  let out = Array::make(16, (0).to_byte())
  for i = 0; i < 16; i = i + 1 {
    out[i] = (state[i] ^ r10_key[i].to_int()).to_byte()
  }

  Bytes::from_array(out)
}
