class_name PaddleAnimationStateMachine
extends RefCounted

signal state_changed(state: StringName)

## The swing states played from the ground, standing or crouched.
const GROUNDED_SWINGS: Array[StringName] = [&"swing_grounded", &"swing_grounded_low"]

var _current_state: StringName = &""
var _swing_pending: bool = false


## Resolves the animation state from footing and motion, emitting [signal state_changed] on change.
func update(grounded: bool, vertical_motion: float, crouching: bool = false) -> void:
	if _swing_pending and _swing_footing_changed(grounded):
		_swing_pending = false

	var new_state: StringName = _resolve_state(grounded, vertical_motion, _swing_pending, crouching)

	if new_state == _current_state:
		return

	_current_state = new_state

	state_changed.emit(_current_state)


## Holds the swing state until [method finish_swing] is called or the footing changes.
func start_swing(grounded: bool, vertical_motion: float, crouching: bool = false) -> void:
	_swing_pending = true
	update(grounded, vertical_motion, crouching)


## Ends the pending swing and resolves the animation state.
func finish_swing(grounded: bool, vertical_motion: float, crouching: bool = false) -> void:
	_swing_pending = false
	update(grounded, vertical_motion, crouching)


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


func _swing_footing_changed(grounded: bool) -> bool:
	if _current_state == &"swing_flying":
		return grounded

	return not grounded and _current_state in GROUNDED_SWINGS


static func _resolve_state(
	grounded: bool, vertical_motion: float, swing_pending: bool, crouching: bool = false
) -> StringName:
	if swing_pending:
		return resolve_swing_state(grounded, crouching)

	if grounded:
		return &"ready_grounded_low" if crouching else &"ready_grounded"

	if not is_zero_approx(vertical_motion):
		return &"flying_up" if vertical_motion < 0.0 else &"flying_down"

	return &"ready_flying"
