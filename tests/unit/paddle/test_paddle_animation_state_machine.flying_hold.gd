extends GutTest

const TRAVEL_DISTANCE: float = 12.0
const HOLD_SECONDS: float = 0.25
const TICKS_PER_SECOND: int = 120
const KEYBOARD_STEP: float = 4.7
const TOUCH_STEP: float = 3.0
const FRAMES_BETWEEN_TOUCH_STEPS: int = 8

var _machine: RefCounted
var _emitted: Array[StringName] = []


func before_each() -> void:
	_machine = load("res://scripts/core/paddle/paddle_animation_state_machine.gd").new(
		TRAVEL_DISTANCE, HOLD_SECONDS, TICKS_PER_SECOND
	)

	_machine.update(false, 0.0)

	watch_signals(_machine)

	_emitted.clear()
	_machine.state_changed.connect(_emitted.append)


func test_ready_flying_stays_when_touch_wobbles_3_pixels_either_way() -> void:
	for step in 40:
		_machine.update(false, TOUCH_STEP if step % 2 == 0 else -TOUCH_STEP)

	assert_eq(_machine.get_state(), &"ready_flying")
	assert_signal_emit_count(_machine, "state_changed", 0)


func test_flying_down_enters_once_when_touch_steps_3_pixels_every_8_frames() -> void:
	for _step in 20:
		_machine.update(false, TOUCH_STEP)

		for _frame in FRAMES_BETWEEN_TOUCH_STEPS - 1:
			_machine.update(false, 0.0)

	assert_eq(_machine.get_state(), &"flying_down")
	assert_signal_emit_count(_machine, "state_changed", 1)


func test_flying_down_enters_on_third_frame_when_keyboard_moves_4_7_pixels_a_frame() -> void:
	_run(KEYBOARD_STEP, 2)

	assert_eq(_machine.get_state(), &"ready_flying")

	_run(KEYBOARD_STEP, 1)

	assert_eq(_machine.get_state(), &"flying_down")


func test_ready_flying_fires_when_motion_stops_for_longer_than_hold() -> void:
	var hold_frames: int = ceili(HOLD_SECONDS * TICKS_PER_SECOND)

	_run(-KEYBOARD_STEP, 10)

	for frame in hold_frames:
		_machine.update(false, 0.0)

		assert_eq(_machine.get_state(), &"flying_up", "frame %d" % frame)

	_machine.update(false, 0.0)

	assert_eq(_machine.get_state(), &"ready_flying")


func test_flying_direction_switches_once_when_motion_reverses() -> void:
	_run(KEYBOARD_STEP, 10)
	_run(-KEYBOARD_STEP, 10)

	assert_eq(_machine.get_state(), &"flying_up")
	assert_signal_emit_count(_machine, "state_changed", 2)


func test_flying_direction_holds_when_motion_reverses_less_than_travel_distance() -> void:
	_run(KEYBOARD_STEP, 10)
	_run(-KEYBOARD_STEP, 2)

	assert_eq(_machine.get_state(), &"flying_down")


func test_flying_up_fires_at_once_when_paddle_leaves_ground() -> void:
	_machine.update(true, 0.0)
	_machine.update(false, -1.0)

	assert_eq(_machine.get_state(), &"flying_up")


func test_states_emitted_keep_flying_through_swing_when_keyboard_runs_up() -> void:
	_run(-KEYBOARD_STEP, 5)
	_machine.start_swing(false)
	_run(-KEYBOARD_STEP, 3)
	_machine.finish_swing(false)
	_run(-KEYBOARD_STEP, 3)

	assert_eq(_emitted, [&"flying_up", &"swing_flying", &"flying_up"] as Array[StringName])


func test_flying_down_fires_when_swing_ends_after_motion_reverses_during_swing() -> void:
	_run(-KEYBOARD_STEP, 5)
	_machine.start_swing(false)
	_run(KEYBOARD_STEP, 5)
	_machine.finish_swing(false)

	assert_eq(_machine.get_state(), &"flying_down")


func test_ready_flying_fires_when_paddle_lands_then_leaves_ground_without_motion() -> void:
	_run(KEYBOARD_STEP, 5)
	_machine.update(true, 0.0)
	_machine.update(false, 0.0)

	assert_eq(_machine.get_state(), &"ready_flying")


func _run(step: float, frames: int) -> void:
	for _frame in frames:
		_machine.update(false, step)
