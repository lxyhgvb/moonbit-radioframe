///|
pub(all) struct EtxLinkEstimator {
  mut successful_acks : Int
  mut total_attempts : Int
} derive(Eq, Debug)

///|
pub fn EtxLinkEstimator::new() -> EtxLinkEstimator {
  { successful_acks: 0, total_attempts: 0 }
}

///|
pub fn EtxLinkEstimator::record_attempt(
  self : EtxLinkEstimator,
  ack_received : Bool,
) -> Unit {
  self.total_attempts = self.total_attempts + 1
  if ack_received {
    self.successful_acks = self.successful_acks + 1
  }
}

///|
pub fn EtxLinkEstimator::calculate_etx_x128(self : EtxLinkEstimator) -> Int {
  if self.total_attempts == 0 || self.successful_acks == 0 {
    1280 // Default ETX = 10.0 (10*128)
  } else {
    let p_forward = self.successful_acks.to_double() /
      self.total_attempts.to_double()
    let etx_double = 1.0 / p_forward
    let scaled = (etx_double * 128.0).to_int()
    if scaled > 6400 {
      6400
    } else if scaled < 128 {
      128
    } else {
      scaled
    }
  }
}
