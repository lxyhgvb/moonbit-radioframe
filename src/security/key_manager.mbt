///|
pub(all) struct KeyEntry {
  key_index : Int
  key_bytes : Bytes
} derive(Eq, Debug)

///|
pub(all) struct ReplayWindowEntry {
  src_addr : UInt
  mut last_frame_counter : UInt
} derive(Eq, Debug)

///|
pub(all) struct SecurityManager {
  keys : Array[KeyEntry]
  replay_table : Array[ReplayWindowEntry]
} derive(Eq, Debug)

///|
pub fn SecurityManager::new() -> SecurityManager {
  { keys: Array::new(), replay_table: Array::new() }
}

///|
pub fn SecurityManager::add_key(
  self : SecurityManager,
  key_index : Int,
  key_bytes : Bytes,
) -> Unit {
  self.keys.push({ key_index, key_bytes })
}

///|
pub fn SecurityManager::get_key(
  self : SecurityManager,
  key_index : Int,
) -> Bytes? {
  for i = 0; i < self.keys.length(); i = i + 1 {
    if self.keys[i].key_index == key_index {
      return Some(self.keys[i].key_bytes)
    }
  }
  None
}

///|
pub fn SecurityManager::validate_frame_counter(
  self : SecurityManager,
  src_addr : UInt,
  frame_counter : UInt,
) -> Bool {
  for i = 0; i < self.replay_table.length(); i = i + 1 {
    let entry = self.replay_table[i]
    if entry.src_addr == src_addr {
      if frame_counter > entry.last_frame_counter {
        entry.last_frame_counter = frame_counter
        return true
      } else {
        return false // Replay attack detected
      }
    }
  }
  self.replay_table.push({ src_addr, last_frame_counter: frame_counter })
  true
}
