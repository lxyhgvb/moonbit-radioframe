///|
test "phy: link budget EIRP and noise floor calculation" {
  let budget = LinkBudgetParams::standard_iot()
  let eirp = budget.calculate_eirp_dbm()
  assert_eq(eirp, 1.15)

  let margin = budget.calculate_link_margin_db(60.0, 10.0)
  assert_true(margin > 0.0)
}
