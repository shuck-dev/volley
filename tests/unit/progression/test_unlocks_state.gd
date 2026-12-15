extends GutTest


func test_unlocks_round_trip() -> void:
	var unlocks := UnlocksState.new()
	unlocks.shop_unlocked = true

	var restored := UnlocksState.new()
	restored.apply_save_dict(unlocks.to_save_dict())

	assert_true(restored.shop_unlocked)


func test_save_from_before_the_shop_upgrade_loads_locked() -> void:
	var unlocks := UnlocksState.new()

	unlocks.apply_save_dict({"shop_unlocked": true})

	assert_false(unlocks.shop_unlocked)
