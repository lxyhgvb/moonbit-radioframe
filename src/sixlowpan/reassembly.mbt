///|
struct ReassemblyBuffer {
  tag : UInt
  source_key : UInt
  datagram_size : Int
  storage : Array[Byte]
  received : Array[Bool]
  ranges : Array[(Int, Int)]
  mut received_count : Int
  mut last_update_ms : UInt64
} derive(Debug)

///|
pub struct Reassembler {
  priv buffers : Array[ReassemblyBuffer]
  priv max_datagrams : Int
  priv timeout_ms : UInt64
} derive(Debug)

///|
pub fn Reassembler::new(
  max_datagrams? : Int = 8,
  timeout_ms? : UInt64 = 60000UL,
) -> Reassembler {
  {
    buffers: Array::new(),
    max_datagrams: if max_datagrams > 0 {
      max_datagrams
    } else {
      1
    },
    timeout_ms,
  }
}

///|
fn Reassembler::find_buffer(
  self : Reassembler,
  tag : UInt,
  source_key : UInt,
) -> Int? {
  for i = 0; i < self.buffers.length(); i = i + 1 {
    if self.buffers[i].tag == tag && self.buffers[i].source_key == source_key {
      return Some(i)
    }
  }
  None
}

///|
fn ranges_overlap(
  left_start : Int,
  left_end : Int,
  right_start : Int,
  right_end : Int,
) -> Bool {
  left_start < right_end && right_start < left_end
}

///|
fn same_range_bytes(
  buffer : ReassemblyBuffer,
  fragment : Fragment,
  start : Int,
  end : Int,
) -> Bool {
  if start != fragment.offset ||
    end != fragment.offset + fragment.payload.length() {
    return false
  }
  for i = 0; i < fragment.payload.length(); i = i + 1 {
    if !buffer.received[fragment.offset + i] ||
      buffer.storage[fragment.offset + i] != fragment.payload[i] {
      return false
    }
  }
  true
}

///|
pub fn Reassembler::push(
  self : Reassembler,
  fragment : Fragment,
  now_ms : UInt64,
) -> Result[ReassemblyEvent, String] {
  match validate_fragment(fragment) {
    Err(error) => return Err(error)
    Ok(_) => ()
  }
  let buffer_index = match self.find_buffer(fragment.tag, fragment.source_key) {
    Some(index) => index
    None => {
      if self.buffers.length() >= self.max_datagrams {
        return Err("6LoWPAN reassembly capacity is exhausted")
      }
      let buffer : ReassemblyBuffer = {
        tag: fragment.tag,
        source_key: fragment.source_key,
        datagram_size: fragment.datagram_size,
        storage: Array::make(fragment.datagram_size, (0).to_byte()),
        received: Array::make(fragment.datagram_size, false),
        ranges: Array::new(),
        received_count: 0,
        last_update_ms: now_ms,
      }
      self.buffers.push(buffer)
      self.buffers.length() - 1
    }
  }
  if self.buffers[buffer_index].datagram_size != fragment.datagram_size {
    return Err("6LoWPAN fragments disagree on datagram size")
  }
  let fragment_end = fragment.offset + fragment.payload.length()
  for range in self.buffers[buffer_index].ranges {
    if ranges_overlap(range.0, range.1, fragment.offset, fragment_end) {
      if same_range_bytes(
          self.buffers[buffer_index],
          fragment,
          range.0,
          range.1,
        ) {
        self.buffers[buffer_index].last_update_ms = now_ms
        return Ok(Duplicate)
      }
      return Err("overlapping 6LoWPAN fragments are not accepted")
    }
  }
  for i = 0; i < fragment.payload.length(); i = i + 1 {
    self.buffers[buffer_index].storage[fragment.offset + i] = fragment.payload[i]
    self.buffers[buffer_index].received[fragment.offset + i] = true
    self.buffers[buffer_index].received_count = self.buffers[buffer_index].received_count +
      1
  }
  self.buffers[buffer_index].ranges.push((fragment.offset, fragment_end))
  self.buffers[buffer_index].last_update_ms = now_ms
  if self.buffers[buffer_index].received_count == fragment.datagram_size {
    let result = Bytes::from_array(self.buffers[buffer_index].storage)
    let _ = self.buffers.remove(buffer_index)
    return Ok(Complete(result))
  }
  Ok(Accepted(self.buffers[buffer_index].received_count))
}

///|
pub fn Reassembler::expire(self : Reassembler, now_ms : UInt64) -> Int {
  let mut removed = 0
  let mut i = 0
  while i < self.buffers.length() {
    if now_ms >= self.buffers[i].last_update_ms &&
      now_ms - self.buffers[i].last_update_ms >= self.timeout_ms {
      let _ = self.buffers.remove(i)
      removed = removed + 1
    } else {
      i = i + 1
    }
  }
  removed
}

///|
pub fn Reassembler::active_count(self : Reassembler) -> Int {
  self.buffers.length()
}

///|
pub fn Reassembler::clear(self : Reassembler) -> Unit {
  while self.buffers.length() > 0 {
    let _ = self.buffers.remove(self.buffers.length() - 1)
  }
}
