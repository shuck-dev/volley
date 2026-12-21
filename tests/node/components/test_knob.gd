extends GutTest

const RIGHT_OF_KNOB := 10.0
const LEFT_OF_KNOB := -10.0

var turn_cases: Array = (
	ParameterFactory
	. named_parameters(
		["button", "press_x", "start_notch", "end_notch", "taken"],
		[
			[MOUSE_BUTTON_WHEEL_UP, 0.0, 2, 3, true],  # wheel up turns one notch up
			[MOUSE_BUTTON_WHEEL_DOWN, 0.0, 3, 2, true],  # wheel down turns one notch down
			[MOUSE_BUTTON_LEFT, RIGHT_OF_KNOB, 2, 3, true],  # click right of the knob turns up
			[MOUSE_BUTTON_LEFT, LEFT_OF_KNOB, 3, 2, true],  # click left of the knob turns down
			[MOUSE_BUTTON_LEFT, LEFT_OF_KNOB, 1, 2, true],  # click left at the first notch bounces up
			[MOUSE_BUTTON_RIGHT, 0.0, 2, 2, false],  # right button turns nothing
		]
	)
)

var _knob: Knob
var _inset: StubInset


class StubInset:
	extends DialInset

	var open := true

	func _ready() -> void:
		pass

	func is_open() -> bool:
		return open


func before_each() -> void:
	_inset = autofree(StubInset.new())
	_knob = Knob.new()
	_knob.hit_area = _inset
	_knob.highest_notch = 5
	_knob.unlocked_notches = 5

	add_child_autofree(_knob)


func test_knob_turns_for_press(row = use_parameters(turn_cases)) -> void:
	_knob.notch = row.start_notch

	var taken: bool = _knob.turn_from_press(row.button, Vector2(row.press_x, 0.0))

	assert_eq(taken, row.taken)
	assert_eq(_knob.notch, row.end_notch)


func test_knob_ignores_press_when_inset_is_closed() -> void:
	_inset.open = false
	_knob.notch = 2

	var taken: bool = _knob.turn_from_press(MOUSE_BUTTON_WHEEL_UP, Vector2.ZERO)

	assert_false(taken)
	assert_eq(_knob.notch, 2)
