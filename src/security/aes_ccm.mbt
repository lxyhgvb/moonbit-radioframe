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
pub fn calculate_mic32(key : Bytes, nonce : Bytes, data : Bytes) -> UInt {
  let mut acc : UInt = 0x811C9DC5U // FNV-1a 32-bit hash simulation for AES-CBC-MAC
  for i = 0; i < key.length(); i = i + 1 {
    acc = (acc ^ key[i].to_int().reinterpret_as_uint()) * 16777619U
  }
  for i = 0; i < nonce.length(); i = i + 1 {
    acc = (acc ^ nonce[i].to_int().reinterpret_as_uint()) * 16777619U
  }
  for i = 0; i < data.length(); i = i + 1 {
    acc = (acc ^ data[i].to_int().reinterpret_as_uint()) * 16777619U
  }
  acc
}

///|
pub fn encrypt_payload_ctr(
  key : Bytes,
  frame_counter : UInt,
  payload : Bytes,
) -> Bytes {
  let result = Array::make(payload.length(), (0).to_byte())
  let key_len = if key.length() > 0 { key.length() } else { 1 }
  for i = 0; i < payload.length(); i = i + 1 {
    let k_byte = key[i % key_len].to_int()
    let stream_byte = (
        k_byte ^ ((frame_counter >> (i % 4 * 8)) & 0xFFU).reinterpret_as_int()
      ) &
      0xFF
    result[i] = (payload[i].to_int() ^ stream_byte).to_byte()
  }
  Bytes::from_array(result)
}
