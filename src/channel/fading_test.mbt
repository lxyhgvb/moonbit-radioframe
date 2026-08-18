///|
test "channel: AWGN noise SNR and BER calculation" {
  let awgn = AwgnNoiseModel::default()
  let snr = awgn.calculate_snr_db(-85.0)
  assert_eq(snr, 20.0)

  let ber_high_snr = snr_to_ber(20.0)
  assert_eq(ber_high_snr, 0.000001)

  let ber_low_snr = snr_to_ber(-5.0)
  assert_eq(ber_low_snr, 0.5)
}

///|
test "channel: Rayleigh fading attenuation sampling" {
  let model = RayleighFadingModel::new(doppler_freq_hz=10.0)
  let atten = model.sample_attenuation_db(9876U)
  assert_true(atten != 0.0)
}
