extends GutTest

# Venue-position bookkeeping on BallState.


func test_venue_position_round_trip() -> void:
	var items := BallState.new()
	items.record_venue_position("ball_a", Vector2(-865.0, 385.0))

	var restored := BallState.new()
	restored.apply_save_dict(items.to_save_dict())

	assert_eq(restored.ball_venue_position, {"ball_a": Vector2(-865.0, 385.0)})


func test_record_venue_position_clears_the_entry_when_given_null() -> void:
	var items := BallState.new()
	items.record_venue_position("ball_a", Vector2(1.0, 2.0))
	items.record_venue_position("ball_a", null)

	assert_false(items.ball_venue_position.has("ball_a"))


func test_record_venue_position_changes_nothing_when_given_null_for_an_unknown_key() -> void:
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
