///|
pub(all) struct LinkBudgetParams {
  tx_power_dbm : Double
  tx_antenna_gain_dbi : Double
  rx_antenna_gain_dbi : Double
  rx_noise_figure_db : Double
  cable_loss_db : Double
} derive(Eq, Debug)

///|
pub fn LinkBudgetParams::standard_iot() -> LinkBudgetParams {
  {
    tx_power_dbm: 0.0,
    tx_antenna_gain_dbi: 2.15, // Dipole antenna
    rx_antenna_gain_dbi: 2.15,
    rx_noise_figure_db: 6.0,
    cable_loss_db: 1.0,
  }
}

///|
pub fn LinkBudgetParams::calculate_eirp_dbm(self : LinkBudgetParams) -> Double {
  self.tx_power_dbm + self.tx_antenna_gain_dbi - self.cable_loss_db
}

///|
pub fn LinkBudgetParams::calculate_thermal_noise_floor_dbm(
  self : LinkBudgetParams,
  bandwidth_hz : Double,
) -> Double {
  // P_noise = -174 dBm/Hz + 10*log10(BW) + NoiseFigure
  let log_bw = @math.log10(bandwidth_hz)
  -174.0 + 10.0 * log_bw + self.rx_noise_figure_db
}

///|
pub fn LinkBudgetParams::calculate_link_margin_db(
  self : LinkBudgetParams,
  path_loss_db : Double,
  required_snr_db : Double,
) -> Double {
  let eirp = self.calculate_eirp_dbm()
  let rx_power_dbm = eirp +
    self.rx_antenna_gain_dbi -
    self.cable_loss_db -
    path_loss_db
  let noise_floor = self.calculate_thermal_noise_floor_dbm(2000000.0) // 2 MHz channel
  let rx_snr = rx_power_dbm - noise_floor
  rx_snr - required_snr_db
}
