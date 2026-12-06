extends GutTest

# Venue-position bookkeeping on BallState.


func test_venue_position_round_trip() -> void:
	var items := BallState.new()
	items.record_venue_position("ball_a", Vector2(-865.0, 385.0))
	var restored := BallState.new()
	restored.apply_save_dict(items.to_save_dict())

	assert_eq(restored.ball_venue_position, {"ball_a": Vector2(-865.0, 385.0)})


func test_null_venue_position_clears_the_entry() -> void:
	var items := BallState.new()
	items.record_venue_position("ball_a", Vector2(1.0, 2.0))
	items.record_venue_position("ball_a", null)

	assert_false(items.ball_venue_position.has("ball_a"))


func test_null_venue_position_on_unknown_key_is_a_no_op() -> void:
	var items := BallState.new()
	items.record_venue_position("ball_a", null)

	assert_eq(items.ball_venue_position.size(), 0)


func test_zero_venue_position_in_old_save_loads_as_unrecorded() -> void:
	var restored := BallState.new()
	restored.apply_save_dict(
		{"ball_venue_position": {"stale": {"x": 0.0, "y": 0.0}, "kept": {"x": 3.0, "y": 4.0}}}
	)

	assert_false(restored.ball_venue_position.has("stale"))
	assert_eq(restored.ball_venue_position.get("kept"), Vector2(3.0, 4.0))
