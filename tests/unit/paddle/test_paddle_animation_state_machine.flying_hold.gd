extends GutTest

const MOTION_THRESHOLD: float = 1.0
const HOLD_FRAMES: int = 6

var _machine: RefCounted


func before_each() -> void:
	_machine = load("res://scripts/core/paddle/paddle_animation_state_machine.gd").new(
		MOTION_THRESHOLD, HOLD_FRAMES
	)


func test_flying_state_holds_when_tiny_moves_alternate_direction() -> void:
	_machine.update(false, -5.0)

	for frame in HOLD_FRAMES:
		_machine.update(false, 0.4 if frame % 2 == 0 else -0.4)

		assert_eq(_machine.get_state(), &"flying_up", "frame %d" % frame)


func test_flying_state_holds_when_one_frame_has_zero_motion() -> void:
	_machine.update(false, 5.0)
	_machine.update(false, 0.0)

	assert_eq(_machine.get_state(), &"flying_down")

	_machine.update(false, 5.0)

	assert_eq(_machine.get_state(), &"flying_down")


func test_ready_flying_fires_when_motion_stops_for_longer_than_hold() -> void:
	_machine.update(false, -5.0)

	for frame in HOLD_FRAMES:
		_machine.update(false, 0.0)

		assert_eq(_machine.get_state(), &"flying_up", "frame %d" % frame)

	_machine.update(false, 0.0)

	assert_eq(_machine.get_state(), &"ready_flying")


func test_flying_direction_switches_when_motion_reverses_past_threshold() -> void:
	_machine.update(false, -5.0)
	_machine.update(false, 5.0)

	assert_eq(_machine.get_state(), &"flying_down")
