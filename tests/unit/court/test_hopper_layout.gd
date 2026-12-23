extends GutTest

const FIRST_TUBE: int = 0
const SECOND_TUBE: int = 1

const BOTTOM: int = 0
const MIDDLE: int = 1

const NO_BALL: int = -1
const SECOND_BALL: int = 1

# Three balls fill the first tube, so the fourth is the bottom of the second.
const FOURTH_BALL: int = 3

var _hopper: HopperLayout


func before_each() -> void:
	_hopper = HopperLayout.new()
	_hopper.capacity = 6
	_hopper.balls_per_tube = 3
	_hopper.foot = Vector2(5.0, -47.0)


func test_press_on_middle_ball_of_first_tube_picks_it() -> void:
	var loaded_count: int = 5
	var press: Vector2 = _hopper.ball_centre(FIRST_TUBE, MIDDLE)

	var picked: int = _hopper.pressed_ball_index(press, loaded_count)

	assert_eq(picked, SECOND_BALL)


func test_press_on_bottom_ball_of_second_tube_picks_it() -> void:
	var loaded_count: int = 5
	var press: Vector2 = _hopper.ball_centre(SECOND_TUBE, BOTTOM)

	var picked: int = _hopper.pressed_ball_index(press, loaded_count)

	assert_eq(picked, FOURTH_BALL)


func test_press_on_empty_hopper_picks_no_ball() -> void:
	var loaded_count: int = 0
	var press: Vector2 = _hopper.ball_centre(FIRST_TUBE, BOTTOM)

	var picked: int = _hopper.pressed_ball_index(press, loaded_count)

	assert_eq(picked, NO_BALL)
