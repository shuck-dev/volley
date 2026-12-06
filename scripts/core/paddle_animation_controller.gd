class_name PaddleAnimationController
extends RefCounted

signal state_changed(state: StringName)

const PaddleSwingMathScript: GDScript = preload("res://scripts/core/paddle_swing_math.gd")

## Physical ceiling on swing playback speed, not a designer tunable.
const MAX_SWING_SPEED_SCALE: float = 3.0

var _sprite_frames: SpriteFrames
var _state_machine: PaddleAnimationStateMachine
var _last_y: float = 0.0
var _vertical_motion: float = 0.0


func _init(initial_y: float, sprite_frames: SpriteFrames = null) -> void:
	_last_y = initial_y
	_sprite_frames = sprite_frames
	_state_machine = PaddleAnimationStateMachine.new()
	_state_machine.state_changed.connect(state_changed.emit)


## Samples vertical motion since the last tick and resolves the new animation state.
func tick(current_y: float, grounded: bool, crouching: bool) -> void:
	_vertical_motion = current_y - _last_y
	_last_y = current_y

	_state_machine.update(grounded, _vertical_motion, crouching)


## Resolves the swing-start state, on contact or ahead of it, after the caller sets any speed-up.
func start_swing(grounded: bool, crouching: bool = false) -> void:
	_state_machine.start_swing(grounded, _vertical_motion, crouching)


## Playback speed for a swing starting now to meet the ball, or -1.0 when it should wait or fast-react on contact.
func anticipated_swing_speed_scale(
	ball_position: Vector2,
	ball_velocity: Vector2,
	racket_position: Vector2,
	grounded: bool,
	crouching: bool = false,
) -> float:
	if is_swing_pending():
		return -1.0

	var contact_time: float = PaddleSwingMathScript.time_to_contact(
		racket_position, ball_position, ball_velocity
	)

	if contact_time < 0.0:
		return -1.0

	var swing_state: StringName = PaddleAnimationStateMachine.resolve_swing_state(
		grounded, crouching
	)

	if _sprite_frames == null or not _sprite_frames.has_animation(swing_state):
		return -1.0

	var contact_frame: int = contact_frame_for(swing_state)
	var base_fps: float = _sprite_frames.get_animation_speed(swing_state)

	if PaddleSwingMathScript.can_wait_for_wind_up(contact_time, contact_frame, base_fps):
		return -1.0

	if not PaddleSwingMathScript.wind_up_fits(
		contact_time, contact_frame, base_fps, MAX_SWING_SPEED_SCALE
	):
		return -1.0

	return PaddleSwingMathScript.speed_scale_for_contact_time(
		contact_time, contact_frame, base_fps, MAX_SWING_SPEED_SCALE
	)


## Frames of `swing_state` played before the racket meets the ball, where a fast-react swing opens.
func contact_frame_for(swing_state: StringName) -> int:
	if _sprite_frames == null or not _sprite_frames.has_animation(swing_state):
		return 0

	return (
		PaddleSwingMathScript
		. resolve_contact_frame(
			GameRules.paddle.swing_contact_frames,
			swing_state,
			GameRules.paddle.swing_default_contact_frame,
			_sprite_frames.get_frame_count(swing_state),
		)
	)


## Whether `state` is a swing played from the ground, standing or crouched.
static func is_grounded_swing(state: StringName) -> bool:
	return state in PaddleAnimationStateMachine.GROUNDED_SWINGS


## Resolves the post-swing state once the swing animation completes.
func finish_swing(grounded: bool, crouching: bool) -> void:
	_state_machine.finish_swing(grounded, _vertical_motion, crouching)


func get_state() -> StringName:
	return _state_machine.get_state()


func is_swing_pending() -> bool:
	return _state_machine.is_swing_pending()
