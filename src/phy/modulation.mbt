///|
pub fn popcnt_u32(val : UInt) -> Int {
  let mut v = val
  let mut count = 0
  while v > 0U {
    if (v & 1U) != 0U {
      count = count + 1
    }
    v = v >> 1
  }
  count
}

///|
pub fn get_ieee802154_chip_sequence(symbol : Int) -> UInt {
  match symbol & 0xF {
    0 => 0xC79E9A2BU
    1 => 0xCB9A6753U
    2 => 0xCC74581AU
    3 => 0xCD1930B4U
    4 => 0xCE621B45U
    5 => 0xCFB8F231U
    6 => 0xC8D3E424U
    7 => 0xC9278E68U
    8 => 0x386165D4U
    9 => 0x346598ACU
    10 => 0x338BA7E5U
    11 => 0x32E6CF4BU
    12 => 0x319DE4BAU
    13 => 0x30470DCEU
    14 => 0x372C1BD1U
    _ => 0x36D87197U
  }
}

///|
pub fn byte_to_symbols(byte_val : Byte) -> (Int, Int) {
  let val = byte_val.to_int()
  let symbol_lo = val & 0xF
  let symbol_hi = (val >> 4) & 0xF
  (symbol_lo, symbol_hi)
}

///|
pub fn dsss_spread_bytes(data : Bytes) -> Array[UInt] {
  let chip_stream = Array::new(capacity=data.length() * 2)
  for i = 0; i < data.length(); i = i + 1 {
    let (s_lo, s_hi) = byte_to_symbols(data[i])
    chip_stream.push(get_ieee802154_chip_sequence(s_lo))
    chip_stream.push(get_ieee802154_chip_sequence(s_hi))
  }
  chip_stream
}

///|
pub fn dsss_demodulate_chips(chips : Array[UInt]) -> Bytes {
  let len = chips.length() / 2
  let result = Array::make(len, (0).to_byte())
  for i = 0; i < len; i = i + 1 {
    let c_lo = chips[i * 2]
    let c_hi = chips[i * 2 + 1]

    let mut best_lo = 0
    let mut min_diff_lo = 33

    let mut best_hi = 0
    let mut min_diff_hi = 33

    for s = 0; s < 16; s = s + 1 {
      let seq = get_ieee802154_chip_sequence(s)
      let diff_lo = popcnt_u32(c_lo ^ seq)
      if diff_lo < min_diff_lo {
        min_diff_lo = diff_lo
        best_lo = s
      }
      let diff_hi = popcnt_u32(c_hi ^ seq)
      if diff_hi < min_diff_hi {
        min_diff_hi = diff_hi
        best_hi = s
      }
    }
    result[i] = ((best_hi << 4) | best_lo).to_byte()
  }
  Bytes::from_array(result)
}
