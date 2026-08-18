///|
pub(all) enum MacCommandType {
  AssociationRequest
  AssociationResponse
  DisassociationNotification
  DataRequest
  PanIdConflictNotification
  BeaconRequest
  CoordinatorRealignment
  GtsRequest
} derive(Eq, Debug)

///|
pub fn MacCommandType::to_byte(self : MacCommandType) -> Byte {
  match self {
    AssociationRequest => (0x01).to_byte()
    AssociationResponse => (0x02).to_byte()
    DisassociationNotification => (0x03).to_byte()
    DataRequest => (0x04).to_byte()
    PanIdConflictNotification => (0x05).to_byte()
    BeaconRequest => (0x07).to_byte()
    CoordinatorRealignment => (0x08).to_byte()
    GtsRequest => (0x09).to_byte()
  }
}

///|
pub fn MacCommandType::from_byte(b : Byte) -> MacCommandType? {
  match b.to_int() {
    1 => Some(AssociationRequest)
    2 => Some(AssociationResponse)
    3 => Some(DisassociationNotification)
    4 => Some(DataRequest)
    5 => Some(PanIdConflictNotification)
    7 => Some(BeaconRequest)
    8 => Some(CoordinatorRealignment)
    9 => Some(GtsRequest)
    _ => None
  }
}

///|
pub(all) struct AssociationRequestPayload {
  capability_information : Byte // Alternate PAN Coordinator, Device Type, Power Source, Receiver On When Idle, Security, Allocate Address
} derive(Eq, Debug)

///|
pub fn AssociationRequestPayload::new(
  device_is_ffd? : Bool = true,
  mains_powered? : Bool = false,
  rx_on_when_idle? : Bool = true,
) -> AssociationRequestPayload {
  let ffd_bit = if device_is_ffd { 1 } else { 0 }
  let power_bit = if mains_powered { 1 } else { 0 }
  let rx_idle_bit = if rx_on_when_idle { 1 } else { 0 }
  let cap = (ffd_bit << 1) | (power_bit << 2) | (rx_idle_bit << 3) | (1 << 7)
  { capability_information: cap.to_byte() }
}

///|
pub fn AssociationRequestPayload::encode(
  self : AssociationRequestPayload,
) -> Bytes {
  Bytes::from_array([
    MacCommandType::AssociationRequest.to_byte(),
    self.capability_information,
  ])
}

///|
pub(all) struct AssociationResponsePayload {
  short_address : UInt
  status : Int // 0x00: Successful, 0x01: PAN at capacity, 0x02: Access denied
} derive(Eq, Debug)

///|
pub fn AssociationResponsePayload::new(
  short_address : UInt,
  status? : Int = 0,
) -> AssociationResponsePayload {
  { short_address, status }
}

///|
pub fn AssociationResponsePayload::encode(
  self : AssociationResponsePayload,
) -> Bytes {
  let arr = Array::make(4, (0).to_byte())
  arr[0] = MacCommandType::AssociationResponse.to_byte()
  arr[1] = (self.short_address & 0xFFU).to_byte()
  arr[2] = ((self.short_address >> 8) & 0xFFU).to_byte()
  arr[3] = (self.status & 0xFF).to_byte()
  Bytes::from_array(arr)
}
