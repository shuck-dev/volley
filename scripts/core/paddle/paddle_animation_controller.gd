## Picks a paddle's animation state and times its swing.

class_name PaddleAnimationController
extends RefCounted

signal state_changed(state: StringName)

## Physical ceiling on swing playback speed, fixed in code.
const MAX_SWING_SPEED_SCALE: float = 3.0

var _sprite_frames: SpriteFrames
var _state_machine: PaddleAnimationStateMachine
var _last_y: float = 0.0


func _init(initial_y: float, sprite_frames: SpriteFrames = null) -> void:
	_last_y = initial_y
	_sprite_frames = sprite_frames

	_state_machine = PaddleAnimationStateMachine.new(
		GameRules.PADDLE.flying_travel_distance,
		GameRules.PADDLE.flying_hold_seconds,
		Engine.physics_ticks_per_second
	)

	_state_machine.state_changed.connect(state_changed.emit)


## Samples vertical motion since the last tick and resolves the new animation state.
func tick(current_y: float, grounded: bool, crouching: bool) -> void:
	var vertical_motion: float = current_y - _last_y
	_last_y = current_y

	_state_machine.update(grounded, vertical_motion, crouching)


## Resolves the swing-start state, on contact or ahead of it, after the caller sets any speed-up.
func start_swing(grounded: bool, crouching: bool = false) -> void:
	_state_machine.start_swing(grounded, crouching)


## Swing playback speed to meet the ball starting now, or -1.0 to wait or fast-react on contact.
func anticipated_swing_speed_scale(
	ball_position: Vector2,
	ball_velocity: Vector2,
	racket_position: Vector2,
	grounded: bool,
	crouching: bool = false,
) -> float:
	if is_swing_pending():
		return -1.0

	var contact_time: float = PaddleSwingMath.time_to_contact(
		racket_position, ball_position, ball_velocity
	)

	if contact_time < 0.0:
		return -1.0

	var swing_state: StringName = PaddleAnimationStateMachine.resolve_swing_state(
		grounded, crouching
	)

	if _sprite_frames == null or not _sprite_frames.has_animation(swing_state):
		return -1.0

	return (
		PaddleSwingMath
		. anticipated_speed_scale(
			contact_time,
			contact_frame_for(swing_state),
			_sprite_frames.get_animation_speed(swing_state),
			MAX_SWING_SPEED_SCALE,
		)
	)


## Frames of [param swing_state] before the racket meets the ball, where a fast-react swing opens.
func contact_frame_for(swing_state: StringName) -> int:
	if _sprite_frames == null or not _sprite_frames.has_animation(swing_state):
		return 0

	return (
		PaddleSwingMath
		. resolve_contact_frame(
			GameRules.PADDLE.swing_contact_frames,
			swing_state,
			GameRules.PADDLE.swing_default_contact_frame,
			_sprite_frames.get_frame_count(swing_state),
		)
	)


## Whether [param state] is a swing played from the ground, standing or crouched.
static func is_grounded_swing(state: StringName) -> bool:
	return state in PaddleAnimationStateMachine.GROUNDED_SWINGS


## Resolves the post-swing state once the swing animation completes.
func finish_swing(grounded: bool, crouching: bool) -> void:
	_state_machine.finish_swing(grounded, crouching)


## Returns the last resolved animation state, empty before the first update.
func get_state() -> StringName:
	return _state_machine.get_state()


## True from a swing starting until it finishes or the footing changes.
func is_swing_pending() -> bool:
	return _state_machine.is_swing_pending()
