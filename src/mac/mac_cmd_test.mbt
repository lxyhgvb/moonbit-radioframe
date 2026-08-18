///|
test "mac: Association Request and Response payload encoding" {
  let req = AssociationRequestPayload::new(
    device_is_ffd=true,
    mains_powered=true,
  )
  let req_bytes = req.encode()
  assert_eq(req_bytes.length(), 2)
  assert_eq(req_bytes[0], (0x01).to_byte())

  let rsp = AssociationResponsePayload::new(0x1234U, status=0)
  let rsp_bytes = rsp.encode()
  assert_eq(rsp_bytes.length(), 4)
  assert_eq(rsp_bytes[0], (0x02).to_byte())
}
