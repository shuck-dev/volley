## Sam's paddle, steered by keys or a drag while [member input_blocked] is false.

class_name PlayerPaddle
extends Paddle

## Emitted when the player presses up, down or Sam himself while [member input_blocked] is true.
signal takeover_requested

## Racket position while grounded-low, swapped in for crouch and low-hit animation states.
@export var low_anchor: Marker2D

## Racket position while grounded and upright, swapped in for the standing animations.
@export var mid_anchor: Marker2D

## What soul motes land on to be collected by the player.
@export var soul_catcher: SoulCatcher

## The area a press drags Sam from.
@export var drag_area: PaddleDragArea

## How far below a grounded Sam a drag must reach before he crouches, in pixels.
@export var drag_crouch_depth := 6.0

var _default_racket_position: Vector2
var _is_dragged := false
var _drag_grip_y := 0.0
var _low_states := [&"ready_grounded_low", &"swing_grounded_low"]
var _mid_states := [&"ready_grounded", &"swing_grounded"]


func _ready() -> void:
	_default_racket_position = racket_hitbox.position

	drag_area.pressed.connect(_on_drag_area_pressed)

	super()


## The smallest return angle off horizontal in degrees, lowered by the return angle upgrade.
func get_return_angle_floor_degrees() -> float:
	return maxf(super() - UpgradeManager.get_bonus(&"return_angle"), 0.0)


## Steering in [code]-1..1[/code] that closes at most [param offset_y] in one [param step].
static func drag_direction(offset_y: float, step: float) -> float:
	if step <= 0.0:
		return 0.0

	return clampf(offset_y / step, -1.0, 1.0)


## Lowest and highest y offsets from the paddle centre its racket can strike at while airborne.
func get_racket_offset_bounds_y() -> Vector2:
	var offset: float = _default_racket_position.y

	return Vector2(offset, offset)


## Lowest and highest y offsets from the paddle centre its racket can strike at while grounded.
func get_grounded_racket_offset_bounds_y() -> Vector2:
	var mid_offset: float = mid_anchor.position.y
	var low_offset: float = low_anchor.position.y

	return Vector2(minf(mid_offset, low_offset), maxf(mid_offset, low_offset))


## Where the racket rests in mid stance, so a ball at or below that height needs the low stance.
func low_stance_offset_y() -> float:
	return mid_anchor.position.y


func _physics_move(delta: float) -> void:
	if input_blocked and _is_steering_just_pressed():
		takeover_requested.emit()

	if input_blocked:
		_is_dragged = false

		return

	var direction: float = _steering_direction(delta)

	if direction > 0.0 and is_grounded():
		velocity = Vector2.ZERO

		return

	velocity = Vector2(0.0, direction * _paddle_speed)
	move_and_slide()
	position.x = _lane_x
	clamp_to_arena()


func _resolved_paddle_speed() -> float:
	return super() + UpgradeManager.get_bonus(&"movement_speed")


func _bind_stat_updates() -> void:
	super()
	UpgradeManager.upgrade_level_changed.connect(_refresh_from_stats.unbind(2))


func _on_animation_state_changed(state: StringName) -> void:
	super(state)

	if state in _low_states:
		racket_hitbox.position = low_anchor.position
	elif state in _mid_states:
		racket_hitbox.position = mid_anchor.position
	else:
		racket_hitbox.position = _default_racket_position


func _is_crouching() -> bool:
	if not is_grounded():
		return false

	if input_blocked:
		return wants_low_stance

	if _is_dragged:
		return _drag_offset_y() > drag_crouch_depth

	return Input.is_action_pressed(&"paddle_down")


func _on_drag_area_pressed(press_position: Vector2) -> void:
	if input_blocked:
		takeover_requested.emit()

	_is_dragged = true
	_drag_grip_y = press_position.y - global_position.y


# A key already held as autoplay turns on is no new press, so it does not turn autoplay off again.
func _is_steering_just_pressed() -> bool:
	return (
		Input.is_action_just_pressed(&"paddle_up") or Input.is_action_just_pressed(&"paddle_down")
	)


func _steering_direction(delta: float) -> float:
	if _is_dragged and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_is_dragged = false

	if _is_dragged:
		return drag_direction(_drag_offset_y(), _paddle_speed * delta)

	return Input.get_axis(&"paddle_up", &"paddle_down")


# The grip keeps the first-pressed point under the touch, so Sam never jumps to centre on it.
func _drag_offset_y() -> float:
	var target_y: float = PointerTracker.world_position(self).y - _drag_grip_y

	return target_y - global_position.y
