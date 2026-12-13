extends GutTest


func test_items_default_values() -> void:
	var items := BallState.new()

	assert_eq(items.ball_levels, {} as Dictionary[String, int])
	assert_eq(items.ball_placement, {} as Dictionary[String, int])


func test_items_round_trip() -> void:
	var items := BallState.new()
	items.ball_levels["test_item"] = 2
	items.ball_placement["test_item"] = 1

	var restored := BallState.new()
	restored.apply_save_dict(items.to_save_dict())

	assert_eq(restored.ball_levels, {"test_item": 2})
	assert_eq(restored.ball_placement, {"test_item": 1})


func test_venue_position_round_trip() -> void:
	var items := BallState.new()
	items.record_venue_position("ball_a", Vector2(-865.0, 385.0))

	var restored := BallState.new()
	restored.apply_save_dict(items.to_save_dict())

	assert_eq(restored.ball_venue_position, {"ball_a": Vector2(-865.0, 385.0)})


func test_record_venue_position_clears_entry_when_given_null() -> void:
	var items := BallState.new()
	items.record_venue_position("ball_a", Vector2(1.0, 2.0))
	items.record_venue_position("ball_a", null)

	assert_false(items.ball_venue_position.has("ball_a"))


func test_record_venue_position_changes_nothing_when_given_null_for_unknown_key() -> void:
	var items := BallState.new()
	items.record_venue_position("ball_a", null)

	assert_eq(items.ball_venue_position.size(), 0)


func test_json_round_trip_loads_whole_number_floats_as_integers() -> void:
	var saved := BallState.new()
	saved.ball_levels = {"ball_a": 3}
	saved.ball_placement = {"ball_a": Placement.Location.ON_COURT}
	saved.ball_slot = {"ball_a": 2}

	var parsed: Dictionary = JSON.parse_string(JSON.stringify(saved.to_save_dict()))
	var loaded := BallState.new()
	loaded.apply_save_dict(parsed)

	assert_typeof(parsed["ball_levels"]["ball_a"], TYPE_FLOAT)
	assert_typeof(loaded.ball_levels["ball_a"], TYPE_INT)
	assert_eq(loaded.ball_levels, {"ball_a": 3})
	assert_eq(loaded.ball_placement, {"ball_a": Placement.Location.ON_COURT})
	assert_eq(loaded.ball_slot, {"ball_a": 2})
