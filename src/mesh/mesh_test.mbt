///|
test "mesh: RPL DIO message encode and decode" {
  let dio = RplDioMessage::new(rpl_instance_id=1, rank=512)
  let bytes = dio.encode()
  assert_eq(bytes.length(), 24)

  let decoded = RplDioMessage::decode(bytes).unwrap()
  assert_eq(decoded.rpl_instance_id, 1)
  assert_eq(decoded.rank, 512)
  assert_eq(decoded.grounded, true)
}

///|
test "mesh: RPL DAO message encode" {
  let target = Bytes::from_array([
    (0xfe).to_byte(),
    (0x80).to_byte(),
    (0x00).to_byte(),
    (0x01).to_byte(),
  ])
  let dao = RplDaoMessage::new(1, 10, target)
  let bytes = dao.encode()
  assert_true(bytes.length() > 5)
}

///|
test "mesh: MRHOF rank calculation and parent hysteresis" {
  let node = DodagNode::non_root(2U)
  assert_eq(node.rank, 65535)

  let updated = node.update_parent(1U, 256, 128) // parent_rank=256, ETX=128 => new_rank=384
  assert_true(updated)
  assert_eq(node.rank, 384)
  assert_eq(node.parent_id, Some(1U))
}
