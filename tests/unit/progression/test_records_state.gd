extends GutTest


func test_records_round_trip() -> void:
	var records := RecordsState.new()
	records.personal_volley_best = 42

	var restored := RecordsState.new()
	restored.apply_save_dict(records.to_save_dict())

	assert_eq(restored.personal_volley_best, 42)
