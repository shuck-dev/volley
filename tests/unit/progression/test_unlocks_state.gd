extends GutTest


func test_unlocks_round_trip() -> void:
	var unlocks := UnlocksState.new()
	unlocks.shop_unlocked = true

	var restored := UnlocksState.new()
	restored.apply_save_dict(unlocks.to_save_dict())

	assert_true(restored.shop_unlocked)
