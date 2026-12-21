extends GutTest

const MOTION_THRESHOLD: float = 1.0
const HOLD_FRAMES: int = 6

var _machine: RefCounted


func before_each() -> void:
	_machine = load("res://scripts/core/paddle/paddle_animation_state_machine.gd").new(
		MOTION_THRESHOLD, HOLD_FRAMES
	)


func test_ready_grounded_animation_fires_when_grounded() -> void:
	_machine.update(true, 0.0)

	assert_eq(_machine.get_state(), &"ready_grounded")


func test_ready_grounded_animation_fires_when_grounded_and_moving() -> void:
	_machine.update(true, 100.0)

	assert_eq(_machine.get_state(), &"ready_grounded")


func test_flying_up_animation_fires_when_moving_up() -> void:
	_machine.update(false, -100.0)

	assert_eq(_machine.get_state(), &"flying_up")


func test_flying_down_animation_fires_when_moving_down() -> void:
	_machine.update(false, 100.0)

	assert_eq(_machine.get_state(), &"flying_down")


func test_ready_flying_animation_fires_when_airborne_and_not_moving() -> void:
	_machine.update(false, 0.0)

	assert_eq(_machine.get_state(), &"ready_flying")


func test_ready_flying_animation_fires_when_motion_is_near_zero() -> void:
	_machine.update(false, 0.000001)

	assert_eq(_machine.get_state(), &"ready_flying")


func test_swing_grounded_animation_fires_when_hit_while_grounded() -> void:
	_machine.start_swing(true, 0.0)

	assert_eq(_machine.get_state(), &"swing_grounded")


func test_swing_flying_animation_fires_when_hit_while_airborne() -> void:
	_machine.start_swing(false, 100.0)

	assert_eq(_machine.get_state(), &"swing_flying")


func test_ready_grounded_animation_fires_when_swing_ends_while_grounded() -> void:
	_machine.start_swing(true, 0.0)

	assert_eq(_machine.get_state(), &"swing_grounded")

	_machine.finish_swing(true, 0.0)

	assert_eq(_machine.get_state(), &"ready_grounded")


func test_flying_down_animation_fires_when_swing_ends_while_moving_down() -> void:
	_machine.update(false, 100.0)
	_machine.start_swing(false, 100.0)

	assert_eq(_machine.get_state(), &"swing_flying")

	_machine.finish_swing(false, 100.0)

	assert_eq(
		_machine.get_state(), &"flying_down", "the live flying animation resumes after the swing"
	)


func test_swing_pending_is_true_when_swing_has_started() -> void:
	_machine.start_swing(true, 0.0)

	assert_true(_machine.is_swing_pending())


func test_swing_pending_is_false_when_no_swing_has_started() -> void:
	assert_false(_machine.is_swing_pending())


func test_flying_swing_holds_when_paddle_stays_airborne() -> void:
	_machine.start_swing(false, 100.0)
	_machine.update(false, -100.0)

	assert_eq(_machine.get_state(), &"swing_flying")
	assert_true(_machine.is_swing_pending())


func test_flying_swing_cancels_when_landing() -> void:
	_machine.start_swing(false, 100.0)
	_machine.update(true, 0.0)

	assert_eq(_machine.get_state(), &"ready_grounded")
	assert_false(_machine.is_swing_pending())


func test_flying_swing_cancels_into_crouch_when_landing_and_down_is_held() -> void:
	_machine.start_swing(false, 100.0)
	_machine.update(true, 0.0, true)

	assert_eq(_machine.get_state(), &"ready_grounded_low")


func test_grounded_swing_cancels_when_paddle_leaves_ground() -> void:
	_machine.start_swing(true, 0.0)

	assert_eq(_machine.get_state(), &"swing_grounded")

	_machine.update(false, -100.0)

	assert_eq(_machine.get_state(), &"flying_up")
	assert_false(_machine.is_swing_pending())


func test_swing_grounded_low_animation_fires_when_hit_while_crouching() -> void:
	_machine.start_swing(true, 0.0, true)

	assert_eq(_machine.get_state(), &"swing_grounded_low")


func test_resolve_swing_state_matches_grounded_crouching_combinations() -> void:
	assert_eq(PaddleAnimationStateMachine.resolve_swing_state(true, false), &"swing_grounded")
	assert_eq(PaddleAnimationStateMachine.resolve_swing_state(true, true), &"swing_grounded_low")
	assert_eq(PaddleAnimationStateMachine.resolve_swing_state(false, false), &"swing_flying")
	assert_eq(
		PaddleAnimationStateMachine.resolve_swing_state(false, true),
		&"swing_flying",
		"airborne always resolves to the flying swing regardless of crouch input",
	)
