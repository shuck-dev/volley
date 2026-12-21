extends GutTest


func test_drag_direction_runs_full_speed_when_finger_is_beyond_one_step() -> void:
	assert_eq(PlayerPaddle.drag_direction(-90.0, 10.0), -1.0)
	assert_eq(PlayerPaddle.drag_direction(90.0, 10.0), 1.0)


func test_drag_direction_closes_offset_exactly_when_finger_is_within_one_step() -> void:
	assert_almost_eq(PlayerPaddle.drag_direction(-4.0, 10.0), -0.4, 0.0001)


func test_drag_direction_holds_still_when_step_is_zero() -> void:
	assert_eq(PlayerPaddle.drag_direction(50.0, 0.0), 0.0)
