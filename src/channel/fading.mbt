///|
pub(all) struct RayleighFadingModel {
  doppler_freq_hz : Double
  sigma : Double
} derive(Eq, Debug)

///|
pub fn RayleighFadingModel::new(
  doppler_freq_hz? : Double = 10.0,
  sigma? : Double = 1.0,
) -> RayleighFadingModel {
  { doppler_freq_hz, sigma }
}

///|
pub fn RayleighFadingModel::sample_attenuation_db(
  self : RayleighFadingModel,
  seed : UInt,
) -> Double {
  let u1 = ((seed.reinterpret_as_int() & 0x7FFFFFFF) % 10000).to_double() /
    10000.0
  let val = if u1 < 0.0001 { 0.0001 } else { u1 }
  // Rayleigh attenuation approximation: -10 * log10(ln(1/u1))
  let ln_val = @math.log10(1.0 / val) * 2.302585092994046 // ln(x) = log10(x) * ln(10)
  let log_val = @math.log10(if ln_val < 0.0001 { 0.0001 } else { ln_val })
  -10.0 * log_val * self.sigma
}

///|
pub(all) struct AwgnNoiseModel {
  noise_floor_dbm : Double
} derive(Eq, Debug)

///|
pub fn AwgnNoiseModel::default() -> AwgnNoiseModel {
  { noise_floor_dbm: -105.0 } // Thermal noise floor for 250kbps 802.15.4
}

///|
pub fn AwgnNoiseModel::calculate_snr_db(
  self : AwgnNoiseModel,
  rssi_dbm : Double,
) -> Double {
  rssi_dbm - self.noise_floor_dbm
}

///|
pub fn snr_to_ber(snr_db : Double) -> Double {
  // Approximate BPSK / O-QPSK BER curve for IEEE 802.15.4
  if snr_db > 12.0 {
    0.000001
  } else if snr_db < 0.0 {
    0.5
  } else {
    0.5 * (0.1 * (12.0 - snr_db))
  }
}
