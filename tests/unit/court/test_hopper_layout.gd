extends GutTest

var _hopper: HopperLayout


func before_each() -> void:
	_hopper = HopperLayout.new()
	_hopper.capacity = 6
	_hopper.balls_per_tube = 3


func test_press_on_bottom_ball_picks_it() -> void:
	assert_eq(_hopper.pressed_ball_index(_hopper.ball_centre(0, 0), 3), 0)


func test_press_near_top_edge_of_middle_ball_picks_it() -> void:
	var near_top_edge := Vector2(0.0, 1.0 - HopperLayout.BALL_RADIUS)

	assert_eq(_hopper.pressed_ball_index(_hopper.ball_centre(0, 1) + near_top_edge, 3), 1)


func test_press_near_bottom_edge_of_middle_ball_picks_it() -> void:
	var near_bottom_edge := Vector2(0.0, HopperLayout.BALL_RADIUS - 1.0)

	assert_eq(_hopper.pressed_ball_index(_hopper.ball_centre(0, 1) + near_bottom_edge, 3), 1)


func test_press_on_ball_in_second_tube_picks_it() -> void:
	assert_eq(_hopper.pressed_ball_index(_hopper.ball_centre(1, 0), 5), 3)


func test_press_high_above_only_ball_in_second_tube_picks_it() -> void:
	assert_eq(_hopper.pressed_ball_index(_hopper.ball_centre(1, 2), 4), 3)


func test_press_on_empty_second_tube_picks_top_ball_of_first_tube() -> void:
	assert_eq(_hopper.pressed_ball_index(_hopper.ball_centre(1, 0), 2), 1)


func test_press_on_empty_hopper_picks_no_ball() -> void:
	assert_eq(_hopper.pressed_ball_index(_hopper.ball_centre(0, 0), 0), -1)
