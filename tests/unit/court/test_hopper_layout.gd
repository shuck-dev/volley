extends GutTest

var _layout := HopperLayout.new()


func before_each() -> void:
	_layout.capacity = 3
	_layout.balls_per_tube = 3
	_layout.tube_width = 28.0
	_layout.foot = Vector2.ZERO


func test_one_tube_holds_the_starting_capacity() -> void:
	assert_eq(_layout.tube_count(), 1)
	assert_almost_eq(_layout.row_width(), 28.0, 0.001)


func test_each_full_tube_adds_one_to_the_row() -> void:
	_layout.capacity = 12

	assert_eq(_layout.tube_count(), 4)
	assert_almost_eq(_layout.row_width(), 112.0, 0.001)


func test_a_part_filled_last_tube_still_counts_as_a_tube() -> void:
	_layout.capacity = 7

	assert_eq(_layout.tube_count(), 3)


func test_the_row_centres_its_tubes_on_the_foot() -> void:
	_layout.capacity = 9
	_layout.foot = Vector2(40, -50)

	assert_almost_eq(_layout.tube_centre_x(0), 12.0, 0.001)
	assert_almost_eq(_layout.tube_centre_x(1), 40.0, 0.001)
	assert_almost_eq(_layout.tube_centre_x(2), 68.0, 0.001)


func test_a_single_tube_stands_on_the_foot() -> void:
	_layout.foot = Vector2(40, -50)

	assert_almost_eq(_layout.tube_centre_x(0), 40.0, 0.001)


func test_the_stack_starts_at_the_foot_and_rises_by_a_ball() -> void:
	_layout.foot = Vector2(0, -50)

	assert_eq(_layout.ball_centre(0, 0), Vector2(0, -50))
	assert_eq(_layout.ball_centre(0, 1), Vector2(0, -70))
	assert_eq(_layout.ball_centre(0, 2), Vector2(0, -90))


func test_the_tube_top_is_the_highest_ball_s_art_edge() -> void:
	_layout.foot = Vector2(0, -50)

	assert_almost_eq(_layout.tube_top_y(), -100.0, 0.001)


func test_the_grab_area_spans_the_row_and_the_stack() -> void:
	_layout.foot = Vector2(0, -50)

	assert_eq(_layout.grab_rect(), Rect2(-14, -100, 28, 60))

	_layout.capacity = 12

	assert_eq(_layout.grab_rect(), Rect2(-56, -100, 112, 60))


func test_the_chassis_is_the_row_plus_its_own_two_ends() -> void:
	assert_almost_eq(_layout.body_width(), 80.0, 0.001)

	_layout.capacity = 12

	assert_almost_eq(_layout.body_width(), 164.0, 0.001)


func test_the_chassis_centres_on_the_row_as_it_grows() -> void:
	_layout.capacity = 12
	_layout.foot = Vector2(40, 0)

	assert_almost_eq(_layout.body_left(), -42.0, 0.001)
	assert_almost_eq(_layout.body_left() + _layout.body_width(), 122.0, 0.001)


func test_the_serve_mouth_sits_on_the_chassis_left_end() -> void:
	assert_eq(_layout.serve_mouth(), Vector2(-38.5, -29.0))


func test_the_dial_cap_sits_inside_the_chassis_right_end() -> void:
	assert_almost_eq(_layout.dial_cap().x, _layout.body_left() + _layout.body_width() - 13.0, 0.001)
	assert_almost_eq(_layout.dial_cap().y, -22.0, 0.001)


func test_the_chassis_ends_stay_clear_of_the_glass_at_full_capacity() -> void:
	_layout.capacity = 12

	var row_left: float = _layout.tube_centre_x(0) - _layout.tube_width * 0.5
	var row_right: float = _layout.tube_centre_x(3) + _layout.tube_width * 0.5

	assert_lt(_layout.serve_mouth().x, row_left)
	assert_gt(_layout.dial_cap().x, row_right)


func test_an_even_row_keeps_its_half_tube_offset() -> void:
	_layout.capacity = 12

	assert_almost_eq(_layout.tube_centre_x(0), -42.0, 0.001)
	assert_almost_eq(_layout.tube_centre_x(3), 42.0, 0.001)


func test_the_middle_band_stretches_a_tube_wider_per_extra_tube() -> void:
	assert_almost_eq(_layout.bay_width(), 0.0, 0.001)

	_layout.capacity = 12

	assert_almost_eq(_layout.bay_width(), 84.0, 0.001)
