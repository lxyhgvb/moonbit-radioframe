///|
pub(all) enum Ipv6AddressClass {
  Unspecified
  Loopback
  LinkLocal
  UniqueLocal
  Multicast
  GlobalUnicast
  Other
} derive(Eq, Debug)

///|
pub fn classify_ipv6_address(address : Ipv6Address) -> Ipv6AddressClass {
  let bytes = address.to_bytes()
  let all_zero = {
    let mut result = true
    for i = 0; i < 16; i = i + 1 {
      if bytes[i] != (0).to_byte() {
        result = false
      }
    }
    result
  }
  if all_zero {
    return Unspecified
  }
  if bytes[0].to_int() == 0 &&
    bytes[1].to_int() == 0 &&
    bytes[2].to_int() == 0 &&
    bytes[3].to_int() == 0 &&
    bytes[4].to_int() == 0 &&
    bytes[5].to_int() == 0 &&
    bytes[6].to_int() == 0 &&
    bytes[7].to_int() == 0 &&
    bytes[8].to_int() == 0 &&
    bytes[9].to_int() == 0 &&
    bytes[10].to_int() == 0 &&
    bytes[11].to_int() == 0 &&
    bytes[12].to_int() == 0 &&
    bytes[13].to_int() == 0 &&
    bytes[14].to_int() == 0 &&
    bytes[15].to_int() == 1 {
    return Loopback
  }
  let first = bytes[0].to_int()
  if first == 0xFF {
    return Multicast
  }
  if first == 0xFE && (bytes[1].to_int() & 0xC0) == 0x80 {
    return LinkLocal
  }
  if (first & 0xFE) == 0xFC {
    return UniqueLocal
  }
  if (first & 0xE0) == 0x20 {
    return GlobalUnicast
  }
  Other
}

///|
pub fn Ipv6Address::classify(self : Ipv6Address) -> Ipv6AddressClass {
  classify_ipv6_address(self)
}

///|
pub fn Ipv6Address::is_unspecified(self : Ipv6Address) -> Bool {
  self.classify() == Unspecified
}

///|
pub fn Ipv6Address::is_loopback(self : Ipv6Address) -> Bool {
  self.classify() == Loopback
}

///|
pub fn Ipv6Address::is_link_local(self : Ipv6Address) -> Bool {
  self.classify() == LinkLocal
}

///|
pub fn Ipv6Address::is_unique_local(self : Ipv6Address) -> Bool {
  self.classify() == UniqueLocal
}

///|
pub fn Ipv6Address::is_multicast(self : Ipv6Address) -> Bool {
  self.classify() == Multicast
}

///|
pub fn Ipv6Address::is_global_unicast(self : Ipv6Address) -> Bool {
  self.classify() == GlobalUnicast
}

///|
pub fn Ipv6Address::interface_identifier(self : Ipv6Address) -> Bytes {
  self.to_bytes().view(start=8).to_owned()
}

///|
pub fn Ipv6Address::with_interface_identifier(
  self : Ipv6Address,
  identifier : Bytes,
) -> Result[Ipv6Address, String] {
  if identifier.length() != 8 {
    return Err("IPv6 interface identifier must contain exactly 8 bytes")
  }
  let bytes = self.to_bytes().to_array()
  for i = 0; i < 8; i = i + 1 {
    bytes[8 + i] = identifier[i]
  }
  Ipv6Address::from_bytes(Bytes::from_array(bytes))
}

///|
pub(all) struct Ipv6Prefix {
  priv network : Ipv6Address
  priv length : Int
} derive(Eq, Debug)

///|
fn mask_address(address : Ipv6Address, prefix_length : Int) -> Ipv6Address {
  let bytes = address.to_bytes().to_array()
  let full_bytes = prefix_length / 8
  let remainder = prefix_length % 8
  if remainder > 0 && full_bytes < 16 {
    let mask = 0xFF << (8 - remainder)
    bytes[full_bytes] = (bytes[full_bytes].to_int() & mask).to_byte()
  }
  let extra = if remainder > 0 { 1 } else { 0 }
  let first_zero = full_bytes + extra
  for i = first_zero; i < 16; i = i + 1 {
    bytes[i] = (0).to_byte()
  }
  Ipv6Address::from_bytes(Bytes::from_array(bytes)).unwrap()
}

///|
pub fn Ipv6Prefix::new(
  address : Ipv6Address,
  prefix_length : Int,
) -> Result[Ipv6Prefix, String] {
  if prefix_length < 0 || prefix_length > 128 {
    return Err("IPv6 prefix length must be between 0 and 128")
  }
  { network: mask_address(address, prefix_length), length: prefix_length } |> Ok
}

///|
pub fn Ipv6Prefix::prefix_length(self : Ipv6Prefix) -> Int {
  self.length
}

///|
pub fn Ipv6Prefix::network_address(self : Ipv6Prefix) -> Ipv6Address {
  self.network
}

///|
pub fn Ipv6Prefix::contains(self : Ipv6Prefix, address : Ipv6Address) -> Bool {
  mask_address(address, self.length) == self.network
}

///|
pub fn Ipv6Prefix::is_host_prefix(self : Ipv6Prefix) -> Bool {
  self.length == 128
}

///|
pub fn Ipv6Prefix::is_default_route(self : Ipv6Prefix) -> Bool {
  self.length == 0
}

///|
pub fn Ipv6Prefix::with_address(
  self : Ipv6Prefix,
  address : Ipv6Address,
) -> Ipv6Address {
  let candidate = mask_address(address, self.length).to_bytes().to_array()
  let host = address.to_bytes()
  let full_bytes = self.length / 8
  let remainder = self.length % 8
  if remainder > 0 && full_bytes < 16 {
    let mask = 0xFF << (8 - remainder)
    candidate[full_bytes] = (candidate[full_bytes].to_int() |
    (host[full_bytes].to_int() & (0xFF ^ mask))).to_byte()
  }
  let extra = if remainder > 0 { 1 } else { 0 }
  let first_host = full_bytes + extra
  for i = first_host; i < 16; i = i + 1 {
    candidate[i] = host[i]
  }
  Ipv6Address::from_bytes(Bytes::from_array(candidate)).unwrap()
}

///|
pub fn ipv6_address_equal_prefix(
  left : Ipv6Address,
  right : Ipv6Address,
  prefix_length : Int,
) -> Result[Bool, String] {
  let prefix = match Ipv6Prefix::new(left, prefix_length) {
    Ok(value) => value
    Err(error) => return Err(error)
  }
  Ok(prefix.contains(right))
}

///|
pub fn ipv6_address_is_unicast(address : Ipv6Address) -> Bool {
  let class = address.classify()
  class != Multicast
}

///|
pub fn ipv6_address_is_routable(address : Ipv6Address) -> Bool {
  match address.classify() {
    Unspecified => false
    Loopback => false
    Multicast => false
    Other => false
    _ => true
  }
}
