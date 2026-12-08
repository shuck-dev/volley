extends GutTest


func test_save_round_trip_restores_every_bought_item() -> void:
	var saved := CatalogueState.new()
	saved.bought = [&"placeholder_crate", &"feeder"]

	var loaded := CatalogueState.new()
	loaded.apply_save_dict(JSON.parse_string(JSON.stringify(saved.to_save_dict())))

	assert_eq(loaded.bought, saved.bought)
	assert_typeof(loaded.bought[0], TYPE_STRING_NAME)


func test_missing_bought_list_loads_as_nothing_bought() -> void:
	var state := _state_with_a_bought_item()
	state.apply_save_dict({})

	assert_true(state.bought.is_empty())


func test_non_array_bought_list_loads_as_nothing_bought() -> void:
	var state := _state_with_a_bought_item()
	state.apply_save_dict({"bought": {"placeholder_crate": true}})

	assert_true(state.bought.is_empty())


func test_non_string_entries_are_dropped() -> void:
	var state := CatalogueState.new()
	state.apply_save_dict({"bought": ["placeholder_crate", 3, null]})

	assert_eq(state.bought, [&"placeholder_crate"] as Array[StringName])


func test_clear_forgets_every_bought_item() -> void:
	var state := _state_with_a_bought_item()
	state.clear()

	assert_true(state.bought.is_empty())


func test_recording_a_new_item_marks_it_bought() -> void:
	var state := CatalogueState.new()

	assert_true(state.record_bought(&"placeholder_crate"))
	assert_true(state.is_bought(&"placeholder_crate"))


func test_recording_an_item_twice_keeps_one_copy() -> void:
	var state := _state_with_a_bought_item()

	assert_false(state.record_bought(&"placeholder_crate"), "a second record is refused")
	assert_eq(state.bought.size(), 1)


func test_an_unrecorded_item_is_not_bought() -> void:
	assert_false(CatalogueState.new().is_bought(&"feeder"))


func _state_with_a_bought_item() -> CatalogueState:
	var state := CatalogueState.new()
	state.bought = [&"placeholder_crate"]

	return state
