extends GutTest


func test_economy_earning_raises_balance_and_total_earned() -> void:
	var economy := EconomyState.new()
	economy.earn(30)

	assert_eq(economy.soul_balance, 30)
	assert_eq(economy.total_soul_earned, 30)


func test_economy_saves_full_balance_when_soul_is_reserved() -> void:
	var economy := EconomyState.new()
	economy.earn(30)
	economy.reserve(10)

	assert_eq(economy.available_soul(), 20)
	assert_eq(economy.to_save_dict()["soul_balance"], 30)


func test_economy_makes_soul_available_again_when_released() -> void:
	var economy := EconomyState.new()
	economy.earn(30)
	economy.reserve(10)
	economy.release(10)

	assert_eq(economy.available_soul(), 30)


func test_economy_lowers_balance_once_when_reserved_soul_is_spent() -> void:
	var economy := EconomyState.new()
	economy.earn(30)
	economy.reserve(10)
	economy.spend_reserved(10)

	assert_eq(economy.soul_balance, 20)
	assert_eq(economy.available_soul(), 20)


func test_economy_reserves_only_available_soul_when_asked_for_more() -> void:
	var economy := EconomyState.new()
	economy.earn(30)

	assert_eq(economy.reserve(40), 30)
	assert_eq(economy.available_soul(), 0)


func test_economy_keeps_reserved_soul_when_more_is_spent() -> void:
	var economy := EconomyState.new()
	economy.earn(30)
	economy.reserve(10)
	economy.spend(30)

	assert_eq(economy.soul_balance, 10)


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
