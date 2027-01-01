extends GutTest

const PRESS_POSITION := Vector2(40.0, -60.0)
const TRAVEL_LIMIT := 10.0
const SECONDS_LIMIT := 0.3
const SHORT_HOLD := 0.1
const LONG_HOLD := 0.4
const FAR_POSITION := PRESS_POSITION + Vector2(0.0, 25.0)

var _gesture: ClickGesture


func before_each() -> void:
	_gesture = ClickGesture.new(PRESS_POSITION, TRAVEL_LIMIT, SECONDS_LIMIT)


func test_short_still_press_is_click() -> void:
	_gesture.advance(PRESS_POSITION, SHORT_HOLD)

	assert_true(_gesture.is_click())


func test_press_is_drag_when_pointer_moves_away_and_back() -> void:
	_gesture.advance(FAR_POSITION, SHORT_HOLD)
	_gesture.advance(PRESS_POSITION, SHORT_HOLD)

	assert_false(_gesture.is_click())


func test_press_is_drag_when_held_too_long() -> void:
	_gesture.advance(PRESS_POSITION, LONG_HOLD)

	assert_false(_gesture.is_click())
