///|
pub(all) struct RplDaoMessage {
  rpl_instance_id : Int
  k_flag : Bool
  d_flag : Bool
  dao_sequence : Int
  target_address : Bytes
} derive(Eq, Debug)

///|
pub fn RplDaoMessage::new(
  rpl_instance_id : Int,
  dao_sequence : Int,
  target_address : Bytes,
) -> RplDaoMessage {
  { rpl_instance_id, k_flag: true, d_flag: false, dao_sequence, target_address }
}

///|
pub fn RplDaoMessage::encode(self : RplDaoMessage) -> Bytes {
  let arr = Array::new(capacity=20)
  arr.push((self.rpl_instance_id & 0xFF).to_byte())

  let k_bit = if self.k_flag { 1 } else { 0 }
  let d_bit = if self.d_flag { 1 } else { 0 }
  arr.push(((k_bit << 7) | (d_bit << 6)).to_byte())
  arr.push((self.dao_sequence & 0xFF).to_byte())

  for i = 0; i < self.target_address.length(); i = i + 1 {
    arr.push(self.target_address[i])
  }

  Bytes::from_array(arr)
}
