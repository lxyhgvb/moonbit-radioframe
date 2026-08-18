///|
test "frame: MAC frame structure validation rules" {
  let fcf = FrameControlField::new(
    dest_addr_mode=Short16,
    src_addr_mode=Short16,
  )
  let header : MacFrameHeader = {
    fcf,
    seq_num: 1,
    dest_pan_id: Some(0x1234U),
    dest_addr: ShortAddress(0x0001U),
    src_pan_id: Some(0x1234U),
    src_addr: ShortAddress(0x0002U),
    aux_sec: None,
  }
  let payload = Bytes::from_array([(0x01).to_byte()])
  let frame = MacFrame::new(header, payload)

  let res = validate_mac_frame_structure(frame)
  assert_true(res is Ok(_))

  let over_payload = Bytes::from_array(Array::make(120, (0xAA).to_byte()))
  let over_frame = MacFrame::new(header, over_payload)
  let err_res = validate_mac_frame_structure(over_frame)
  assert_true(err_res is Err(_))
}
