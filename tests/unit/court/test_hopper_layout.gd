extends GutTest

var _hopper: HopperLayout


func before_each() -> void:
	_hopper = HopperLayout.new()
	_hopper.capacity = 6
	_hopper.balls_per_tube = 3


func test_press_on_bottom_ball_picks_it() -> void:
	assert_eq(_hopper.nearest_ball(_hopper.ball_centre(0, 0), 3), 0)


func test_press_near_edge_of_middle_ball_picks_it() -> void:
	var near_top_edge := Vector2(0.0, 1.0 - HopperLayout.BALL_RADIUS)

	assert_eq(_hopper.nearest_ball(_hopper.ball_centre(0, 1) + near_top_edge, 3), 1)


func test_press_on_ball_in_second_tube_picks_it() -> void:
	assert_eq(_hopper.nearest_ball(_hopper.ball_centre(1, 0), 5), 3)


func test_press_above_short_stack_picks_its_top_ball() -> void:
	assert_eq(_hopper.nearest_ball(_hopper.ball_centre(1, 2), 5), 4)


func test_press_on_empty_hopper_picks_no_ball() -> void:
	assert_eq(_hopper.nearest_ball(_hopper.ball_centre(0, 0), 0), -1)
