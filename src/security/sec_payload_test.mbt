///|
test "security: SecurityControlField byte conversion" {
  let scf : SecurityControlField = { security_level: EncMic32, key_id_mode: 1 }
  let b = scf.to_byte()
  let decoded = SecurityControlField::from_byte(b)
  assert_eq(decoded.security_level, EncMic32)
  assert_eq(decoded.key_id_mode, 1)
}
