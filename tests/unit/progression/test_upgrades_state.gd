extends GutTest


func test_save_round_trip_restores_every_level() -> void:
	var saved := UpgradesState.new()
	saved.levels = {&"movement_speed": 3, &"return_angle": 1}

	var loaded := UpgradesState.new()
	loaded.apply_save_dict(JSON.parse_string(JSON.stringify(saved.to_save_dict())))

	assert_eq(loaded.levels, saved.levels)


func test_save_round_trip_restores_revealed_upgrades_as_string_names() -> void:
	var saved := UpgradesState.new()
	saved.revealed = [&"feed_rate"]

	var loaded := UpgradesState.new()
	loaded.apply_save_dict(JSON.parse_string(JSON.stringify(saved.to_save_dict())))

	assert_eq(loaded.revealed, saved.revealed)
	assert_typeof(loaded.revealed[0], TYPE_STRING_NAME)


func test_revealed_loads_empty_when_missing() -> void:
	var state := UpgradesState.new()
	state.revealed = [&"feed_rate"]
	state.apply_save_dict({})

	assert_true(state.revealed.is_empty())


func test_levels_load_as_empty_set_when_missing() -> void:
	var state := _state_with_a_level()
	state.apply_save_dict({})

	assert_true(state.levels.is_empty())


func test_levels_load_as_empty_set_when_not_dictionary() -> void:
	var state := _state_with_a_level()
	state.apply_save_dict({"levels": [1, 2]})

	assert_true(state.levels.is_empty())


func test_levels_load_as_string_names_with_integer_levels_when_keys_are_plain_strings() -> void:
	var state := UpgradesState.new()
	state.apply_save_dict({"levels": {"movement_speed": 2.0}})

	var key: Variant = state.levels.keys()[0]

	assert_typeof(key, TYPE_STRING_NAME)
	assert_typeof(state.levels[&"movement_speed"], TYPE_INT)
	assert_eq(state.levels[&"movement_speed"], 2)


func _state_with_a_level() -> UpgradesState:
	var state := UpgradesState.new()
	state.levels = {&"movement_speed": 1}

	return state
