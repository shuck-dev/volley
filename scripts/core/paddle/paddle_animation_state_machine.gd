## Works out a paddle's animation state from its movement and swings.

class_name PaddleAnimationStateMachine
extends RefCounted

signal state_changed(state: StringName)

## The swing states played from the ground, standing or crouched.
const GROUNDED_SWINGS: Array[StringName] = [&"swing_grounded", &"swing_grounded_low"]

var _current_state: StringName = &""
var _swing_pending: bool = false
var _travel_distance: float
var _hold_frames: int
var _position: float = 0.0
var _rest_position: float = 0.0
var _flying_direction: float = 0.0
var _furthest_position: float = 0.0
var _frames_without_progress: int = 0
var _was_grounded: bool = false


func _init(travel_distance: float, hold_seconds: float, ticks_per_second: int) -> void:
	_travel_distance = travel_distance
	_hold_frames = ceili(hold_seconds * ticks_per_second)


## Adds this tick's vertical motion in pixels, then resolves the state, emitting on change.
func update(grounded: bool, vertical_motion: float, crouching: bool = false) -> void:
	_position += vertical_motion

	_track_travel(grounded, vertical_motion)
	_resolve(grounded, crouching)


## Holds the swing state until [method finish_swing] is called or the footing changes.
func start_swing(grounded: bool, crouching: bool = false) -> void:
	_swing_pending = true
	_resolve(grounded, crouching)


## Ends the pending swing and resolves the animation state.
func finish_swing(grounded: bool, crouching: bool = false) -> void:
	_swing_pending = false
	_resolve(grounded, crouching)


## Returns the last resolved animation state, empty before the first update.
func get_state() -> StringName:
	return _current_state


## True from a swing starting until it finishes or the footing changes.
func is_swing_pending() -> bool:
	return _swing_pending


## Returns the swing state for [param grounded] and [param crouching], ahead of starting a swing.
static func resolve_swing_state(grounded: bool, crouching: bool = false) -> StringName:
	if grounded:
		return &"swing_grounded_low" if crouching else &"swing_grounded"

	return &"swing_flying"


func _resolve(grounded: bool, crouching: bool) -> void:
	if _swing_pending and _swing_footing_changed(grounded):
		_swing_pending = false

	var new_state: StringName = _resolve_state(grounded, _swing_pending, crouching)

	if new_state == _current_state:
		return

	_current_state = new_state

	state_changed.emit(_current_state)


func _swing_footing_changed(grounded: bool) -> bool:
	if _current_state == &"swing_flying":
		return grounded

	return not grounded and _current_state in GROUNDED_SWINGS


func _resolve_state(grounded: bool, swing_pending: bool, crouching: bool) -> StringName:
	if swing_pending:
		return resolve_swing_state(grounded, crouching)

	if grounded:
		return &"ready_grounded_low" if crouching else &"ready_grounded"

	if _flying_direction == 0.0:
		return &"ready_flying"

	return &"flying_up" if _flying_direction < 0.0 else &"flying_down"


func _track_travel(grounded: bool, vertical_motion: float) -> void:
	if grounded:
		_rest_here()
		_was_grounded = true

		return

	if _was_grounded:
		_was_grounded = false

		if not is_zero_approx(vertical_motion):
			_fly(signf(vertical_motion))

		return

	if _flying_direction == 0.0:
		_start_flying_when_travelled()
	else:
		_follow_flying()


func _start_flying_when_travelled() -> void:
	var travel: float = _position - _rest_position

	if absf(travel) >= _travel_distance:
		_fly(signf(travel))


func _follow_flying() -> void:
	var progress: float = (_position - _furthest_position) * _flying_direction

	if progress > 0.0:
		_furthest_position = _position
		_frames_without_progress = 0

		return

	if -progress >= _travel_distance:
		_fly(-_flying_direction)

		return

	_frames_without_progress += 1

	if _frames_without_progress > _hold_frames:
		_rest_here()


func _fly(direction: float) -> void:
	_flying_direction = direction
	_furthest_position = _position
	_frames_without_progress = 0


func _rest_here() -> void:
	_rest_position = _position
	_flying_direction = 0.0
	_frames_without_progress = 0
