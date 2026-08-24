///|
fn address_with_prefix(prefix_byte : Int, iid_byte : Int) -> Ipv6Address {
  let bytes = Array::make(16, (0).to_byte())
  bytes[0] = (0xFE).to_byte()
  bytes[1] = (0x80).to_byte()
  bytes[8] = prefix_byte.to_byte()
  bytes[9] = iid_byte.to_byte()
  Ipv6Address::from_bytes(Bytes::from_array(bytes)).unwrap()
}

///|
test "sixlowpan address: classifies special and routable address ranges" {
  let unspecified = Ipv6Address::from_bytes(Bytes::new(16)).unwrap()
  assert_eq(classify_ipv6_address(unspecified), Unspecified)
  assert_true(unspecified.is_unspecified())

  let loopback_bytes = Array::make(16, (0).to_byte())
  loopback_bytes[15] = (1).to_byte()
  let loopback = Ipv6Address::from_bytes(Bytes::from_array(loopback_bytes)).unwrap()
  assert_eq(classify_ipv6_address(loopback), Loopback)
  assert_true(loopback.is_loopback())

  let link_local = address_with_prefix(1, 2)
  assert_eq(classify_ipv6_address(link_local), LinkLocal)
  assert_true(link_local.is_link_local())

  let unique_local_bytes = Array::make(16, (0).to_byte())
  unique_local_bytes[0] = (0xFC).to_byte()
  let unique_local = Ipv6Address::from_bytes(
    Bytes::from_array(unique_local_bytes),
  ).unwrap()
  assert_eq(classify_ipv6_address(unique_local), UniqueLocal)
  assert_true(unique_local.is_unique_local())

  let multicast_bytes = Array::make(16, (0).to_byte())
  multicast_bytes[0] = (0xFF).to_byte()
  let multicast = Ipv6Address::from_bytes(Bytes::from_array(multicast_bytes)).unwrap()
  assert_eq(classify_ipv6_address(multicast), Multicast)
  assert_true(multicast.is_multicast())
}

///|
test "sixlowpan address: prefix matching masks host bits" {
  let address = Ipv6Address::from_bytes(
    Bytes::from_array([
      (0x20).to_byte(),
      (0x01).to_byte(),
      (0x0D).to_byte(),
      (0xB8).to_byte(),
      (0x12).to_byte(),
      (0x34).to_byte(),
      (0x56).to_byte(),
      (0x78).to_byte(),
      (0xAA).to_byte(),
      (0xBB).to_byte(),
      (0xCC).to_byte(),
      (0xDD).to_byte(),
      (0xEE).to_byte(),
      (0xFF).to_byte(),
      (0x01).to_byte(),
      (0x02).to_byte(),
    ]),
  ).unwrap()
  let prefix = Ipv6Prefix::new(address, 64).unwrap()
  assert_true(prefix.contains(address))
  let another = Ipv6Address::from_bytes(
    Bytes::from_array([
      (0x20).to_byte(),
      (0x01).to_byte(),
      (0x0D).to_byte(),
      (0xB8).to_byte(),
      (0x12).to_byte(),
      (0x34).to_byte(),
      (0x56).to_byte(),
      (0x78).to_byte(),
      (1).to_byte(),
      (2).to_byte(),
      (3).to_byte(),
      (4).to_byte(),
      (5).to_byte(),
      (6).to_byte(),
      (7).to_byte(),
      (8).to_byte(),
    ]),
  ).unwrap()
  assert_true(prefix.contains(another))
  let outside = Ipv6Address::from_bytes(
    Bytes::from_array(Array::make(16, (0xFF).to_byte())),
  ).unwrap()
  assert_true(!prefix.contains(outside))
  assert_eq(
    prefix.network_address(),
    Ipv6Address::from_bytes(
      Bytes::from_array([
        (0x20).to_byte(),
        (0x01).to_byte(),
        (0x0D).to_byte(),
        (0xB8).to_byte(),
        (0x12).to_byte(),
        (0x34).to_byte(),
        (0x56).to_byte(),
        (0x78).to_byte(),
        (0).to_byte(),
        (0).to_byte(),
        (0).to_byte(),
        (0).to_byte(),
        (0).to_byte(),
        (0).to_byte(),
        (0).to_byte(),
        (0).to_byte(),
      ]),
    ).unwrap(),
  )
}

///|
test "sixlowpan address: validates prefix boundaries and interface identifiers" {
  let address = address_with_prefix(0x12, 0x34)
  assert_true(Ipv6Prefix::new(address, 0) is Ok(_))
  assert_true(Ipv6Prefix::new(address, 128) is Ok(_))
  assert_true(Ipv6Prefix::new(address, -1) is Err(_))
  assert_true(Ipv6Prefix::new(address, 129) is Err(_))
  assert_eq(address.interface_identifier().length(), 8)

  let replacement = Bytes::from_array([
    (0).to_byte(),
    (1).to_byte(),
    (2).to_byte(),
    (3).to_byte(),
    (4).to_byte(),
    (5).to_byte(),
    (6).to_byte(),
    (7).to_byte(),
  ])
  let changed = address.with_interface_identifier(replacement).unwrap()
  assert_eq(changed.interface_identifier(), replacement)
  assert_eq(changed.to_bytes()[0], address.to_bytes()[0])
  assert_true(address.with_interface_identifier(Bytes::new(7)) is Err(_))
}
