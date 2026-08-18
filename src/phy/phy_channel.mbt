///|
pub fn get_channel_frequency_mhz(
  channel_number : Int,
) -> Result[Double, String] {
  if channel_number < 11 || channel_number > 26 {
    return Err("IEEE 802.15.4 2.4GHz channels must be between 11 and 26")
  }
  // Fc = 2405 + 5 * (k - 11) MHz
  let freq = 2405.0 + 5.0 * (channel_number - 11).to_double()
  Ok(freq)
}
