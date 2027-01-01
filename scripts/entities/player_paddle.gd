## Sam's paddle, steered by keys or a drag while [member input_blocked] is false.

class_name PlayerPaddle
extends Paddle

## Emitted when the player presses up, down or Sam himself while [member input_blocked] is true.
signal takeover_requested

## What soul motes land on to be collected by the player.
@export var soul_catcher: SoulCatcher

## The area a press drags Sam from.
@export var drag_area: PaddleDragArea

## The halo over Sam's head.
@export var halo: HelpingHandHalo

## How far below a grounded Sam a drag must reach before he crouches, in pixels.
@export var drag_crouch_depth := 6.0

var _is_dragged := false
var _drag_grip_y := 0.0


func _ready() -> void:
	drag_area.pressed.connect(_on_drag_area_pressed)

	super()


## The smallest return angle off horizontal in degrees, lowered by the return angle upgrade.
func get_return_angle_floor_degrees() -> float:
	return maxf(super() - UpgradeManager.get_bonus(&"return_angle"), 0.0)


## True while the cursor is over Sam or dragging him.
func is_hovered_or_dragged() -> bool:
	# A quick drag leaves Sam behind, as he only moves at his own speed.
	return _is_dragged or drag_area.is_hovered()


## Steering in [code]-1..1[/code] that closes at most [param offset_y] in one [param step].
static func drag_direction(offset_y: float, step: float) -> float:
	if step <= 0.0:
		return 0.0

	return clampf(offset_y / step, -1.0, 1.0)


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


func _is_crouching() -> bool:
	if input_blocked:
		return super()

	if not is_grounded():
		return false

	if _is_dragged:
		return _drag_offset_y() > drag_crouch_depth

	return Input.is_action_pressed(&"paddle_down")


func _on_drag_area_pressed(press_position: Vector2) -> void:
	if input_blocked:
		takeover_requested.emit()

	_is_dragged = true
	_drag_grip_y = press_position.y - global_position.y


# A key still held when Sam goes back to playing alone must not take over again.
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
