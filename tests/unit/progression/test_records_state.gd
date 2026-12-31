extends GutTest


func test_records_round_trip() -> void:
	var records := RecordsState.new()
	records.personal_volley_best = 42

	var restored := RecordsState.new()
	restored.apply_save_dict(records.to_save_dict())

	assert_eq(restored.personal_volley_best, 42)


func test_records_raise_personal_best_when_volley_passes_it() -> void:
	var records := RecordsState.new()
	var longer_volley := 43
	records.personal_volley_best = 42

	records.record_volley(longer_volley)

	assert_eq(records.personal_volley_best, longer_volley)


func test_records_keep_personal_best_when_volley_is_shorter() -> void:
	var records := RecordsState.new()
	var personal_best := 42
	records.personal_volley_best = personal_best

	records.record_volley(1)

	assert_eq(records.personal_volley_best, personal_best)
