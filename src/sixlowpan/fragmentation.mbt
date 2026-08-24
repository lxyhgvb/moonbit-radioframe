///|
fn validate_fragment(fragment : Fragment) -> Result[Unit, String] {
  if fragment.tag > 0xFFFFU {
    return Err("6LoWPAN fragment tag must fit in 16 bits")
  }
  if fragment.datagram_size <= 0 || fragment.datagram_size > 2047 {
    return Err("6LoWPAN datagram size must fit in 11 bits")
  }
  if fragment.payload.length() == 0 {
    return Err("6LoWPAN fragments cannot have an empty payload")
  }
  if fragment.offset < 0 || fragment.offset >= fragment.datagram_size {
    return Err("6LoWPAN fragment offset is outside the datagram")
  }
  if fragment.offset + fragment.payload.length() > fragment.datagram_size {
    return Err("6LoWPAN fragment exceeds its datagram size")
  }
  if fragment.is_first != (fragment.offset == 0) {
    return Err("6LoWPAN first-fragment flag disagrees with the offset")
  }
  let reaches_end = fragment.offset + fragment.payload.length() ==
    fragment.datagram_size
  if fragment.is_last != reaches_end {
    return Err("6LoWPAN last-fragment flag disagrees with the payload range")
  }
  if !fragment.is_last && fragment.payload.length() % 8 != 0 {
    return Err("non-final 6LoWPAN fragments must be eight-byte aligned")
  }
  if !fragment.is_first && fragment.offset % 8 != 0 {
    return Err("6LoWPAN fragment offsets use eight-byte units")
  }
  Ok(())
}

///|
pub fn Fragment::encode(self : Fragment) -> Bytes {
  let size = self.datagram_size
  let base = if self.is_first { 0xC0 } else { 0xE0 }
  let header_length = if self.is_first { 4 } else { 5 }
  let arr = Array::new(capacity=header_length + self.payload.length())
  arr.push((base | ((size >> 8) & 0x07)).to_byte())
  arr.push(size.to_byte())
  arr.push((self.tag >> 8).to_byte())
  arr.push(self.tag.to_byte())
  if !self.is_first {
    arr.push((self.offset / 8).to_byte())
  }
  for i = 0; i < self.payload.length(); i = i + 1 {
    arr.push(self.payload[i])
  }
  Bytes::from_array(arr)
}

///|
pub fn fragment_payload(
  payload : Bytes,
  mtu : Int,
  tag : UInt,
  source_key? : UInt = 0U,
) -> Result[Array[Fragment], String] {
  let total = payload.length()
  if total <= 0 || total > 2047 {
    return Err("6LoWPAN payload must contain 1..2047 bytes")
  }
  if tag > 0xFFFFU {
    return Err("6LoWPAN fragment tag must fit in 16 bits")
  }
  if mtu < 5 {
    return Err("6LoWPAN MTU is too small for a fragment header")
  }
  let first_capacity = mtu - 4
  if total <= first_capacity {
    let result = Array::new(capacity=1)
    result.push({
      tag,
      datagram_size: total,
      offset: 0,
      source_key,
      payload,
      is_first: true,
      is_last: true,
    })
    return Ok(result)
  }
  let continuation_capacity = mtu - 5
  let first_length = first_capacity / 8 * 8
  let continuation_length = continuation_capacity / 8 * 8
  if first_length < 8 || continuation_length < 8 {
    return Err("MTU cannot carry an aligned non-final fragment")
  }
  let result = Array::new()
  let mut offset = 0
  let mut first = true
  while offset < total {
    let remaining = total - offset
    let capacity = if first { first_length } else { continuation_length }
    let length = if remaining <= capacity { remaining } else { capacity }
    if length <= 0 {
      return Err("fragmentation produced an empty fragment")
    }
    let fragment : Fragment = {
      tag,
      datagram_size: total,
      offset,
      source_key,
      payload: payload.view(start=offset, end=offset + length).to_owned(),
      is_first: first,
      is_last: offset + length == total,
    }
    match validate_fragment(fragment) {
      Err(error) => return Err(error)
      Ok(_) => result.push(fragment)
    }
    offset = offset + length
    first = false
  }
  Ok(result)
}

///|
pub fn parse_fragment(
  bytes : Bytes,
  source_key? : UInt = 0U,
) -> Result[Fragment, String] {
  if bytes.length() < 4 {
    return Err("6LoWPAN fragment header is truncated")
  }
  let dispatch = bytes[0].to_int()
  let is_first = (dispatch & 0xF8) == 0xC0
  let is_continuation = (dispatch & 0xF8) == 0xE0
  if !is_first && !is_continuation {
    return Err("payload does not contain a 6LoWPAN fragmentation dispatch")
  }
  let datagram_size = ((dispatch & 0x07) << 8) | bytes[1].to_int()
  if datagram_size <= 0 || datagram_size > 2047 {
    return Err("6LoWPAN fragment carries an invalid datagram size")
  }
  let tag = (bytes[2].to_int().reinterpret_as_uint() << 8) |
    bytes[3].to_int().reinterpret_as_uint()
  let header_length = if is_first { 4 } else { 5 }
  if bytes.length() <= header_length {
    return Err("6LoWPAN fragment has no payload")
  }
  let offset = if is_first { 0 } else { bytes[4].to_int() * 8 }
  let payload = bytes.view(start=header_length).to_owned()
  let fragment : Fragment = {
    tag,
    datagram_size,
    offset,
    source_key,
    payload,
    is_first,
    is_last: offset + payload.length() == datagram_size,
  }
  match validate_fragment(fragment) {
    Err(error) => Err(error)
    Ok(_) => Ok(fragment)
  }
}
