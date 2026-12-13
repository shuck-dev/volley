extends GutTest


func test_economy_earning_raises_balance_and_total_earned() -> void:
	var economy := EconomyState.new()
	economy.earn(30)

	assert_eq(economy.soul_balance, 30)
	assert_eq(economy.total_soul_earned, 30)


func test_economy_refund_undoes_spend_and_leaves_total_earned() -> void:
	var economy := EconomyState.new()
	economy.earn(30)

	var balance_before: int = economy.soul_balance
	economy.spend(10)

	assert_lt(economy.soul_balance, balance_before)

	economy.refund(10)

	assert_eq(economy.soul_balance, balance_before)
	assert_eq(economy.total_soul_earned, balance_before)


func test_economy_spending_part_keeps_total_earned() -> void:
	var economy := EconomyState.new()
	economy.earn(30)
	economy.spend(10)

	assert_gt(economy.soul_balance, 0)
	assert_eq(economy.total_soul_earned, 30)


func test_economy_spending_all_or_more_leaves_zero(points = use_parameters([30, 31])) -> void:
	var economy := EconomyState.new()
	economy.earn(30)
	economy.spend(points)

	assert_eq(economy.soul_balance, 0)


func test_economy_default_values() -> void:
	var economy := EconomyState.new()

	assert_eq(economy.soul_balance, 0)
	assert_eq(economy.total_soul_earned, 0)


func test_economy_round_trip() -> void:
	var economy := EconomyState.new()
	economy.soul_balance = 500
	economy.total_soul_earned = 1234

	var restored := EconomyState.new()
	restored.apply_save_dict(economy.to_save_dict())

	assert_eq(restored.soul_balance, 500)
	assert_eq(restored.total_soul_earned, 1234)


func test_economy_missing_keys_use_defaults() -> void:
	var restored := EconomyState.new()
	restored.apply_save_dict({})

	assert_eq(restored.soul_balance, 0)
	assert_eq(restored.total_soul_earned, 0)


func test_economy_clear() -> void:
	var economy := EconomyState.new()
	economy.soul_balance = 500
	economy.total_soul_earned = 999
	economy.clear()

	assert_eq(economy.soul_balance, 0)
	assert_eq(economy.total_soul_earned, 0)
