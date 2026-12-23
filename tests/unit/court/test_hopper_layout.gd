extends GutTest

const FIRST_TUBE: int = 0
const SECOND_TUBE: int = 1

const BOTTOM: int = 0
const MIDDLE: int = 1
const TOP: int = 2

const NO_BALL: int = -1
const SECOND_BALL: int = 1
const THIRD_BALL: int = 2

# Three balls fill the first tube, so the fourth is the bottom of the second.
const FOURTH_BALL: int = 3

var _hopper: HopperLayout


func before_each() -> void:
	_hopper = HopperLayout.new()
	_hopper.capacity = 6
	_hopper.balls_per_tube = 3
	_hopper.foot = Vector2(5.0, -47.0)


func test_press_near_top_edge_of_middle_ball_picks_it() -> void:
	var loaded_count: int = 3
	var near_top_edge := Vector2(0.0, 1.0 - HopperLayout.BALL_RADIUS)
	var press: Vector2 = _hopper.ball_centre(FIRST_TUBE, MIDDLE) + near_top_edge

	var picked: int = _hopper.pressed_ball_index(press, loaded_count)

	assert_eq(picked, SECOND_BALL)


func test_press_near_bottom_edge_of_middle_ball_picks_it() -> void:
	var loaded_count: int = 3
	var near_bottom_edge := Vector2(0.0, HopperLayout.BALL_RADIUS - 1.0)
	var press: Vector2 = _hopper.ball_centre(FIRST_TUBE, MIDDLE) + near_bottom_edge

	var picked: int = _hopper.pressed_ball_index(press, loaded_count)

	assert_eq(picked, SECOND_BALL)


func test_press_near_right_edge_of_top_ball_in_first_tube_picks_it() -> void:
	var loaded_count: int = 5
	var near_right_edge := Vector2(_hopper.tube_width * 0.5 - 1.0, 0.0)
	var press: Vector2 = _hopper.ball_centre(FIRST_TUBE, TOP) + near_right_edge

	var picked: int = _hopper.pressed_ball_index(press, loaded_count)

	assert_eq(picked, THIRD_BALL)


func test_press_on_bottom_ball_of_second_tube_picks_it() -> void:
	var loaded_count: int = 5
	var press: Vector2 = _hopper.ball_centre(SECOND_TUBE, BOTTOM)

	var picked: int = _hopper.pressed_ball_index(press, loaded_count)

	assert_eq(picked, FOURTH_BALL)


func test_press_40_px_above_only_ball_in_second_tube_picks_it() -> void:
	var loaded_count: int = 4
	var press: Vector2 = _hopper.ball_centre(SECOND_TUBE, TOP)

	var picked: int = _hopper.pressed_ball_index(press, loaded_count)

	assert_eq(picked, FOURTH_BALL)


func test_press_on_empty_second_tube_picks_top_ball_of_first_tube() -> void:
	var loaded_count: int = 3
	var press: Vector2 = _hopper.ball_centre(SECOND_TUBE, BOTTOM)

	var picked: int = _hopper.pressed_ball_index(press, loaded_count)

	assert_eq(picked, THIRD_BALL)


func test_press_on_empty_hopper_picks_no_ball() -> void:
	var loaded_count: int = 0
	var press: Vector2 = _hopper.ball_centre(FIRST_TUBE, BOTTOM)

	var picked: int = _hopper.pressed_ball_index(press, loaded_count)

	assert_eq(picked, NO_BALL)
