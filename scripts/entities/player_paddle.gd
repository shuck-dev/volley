## Sam's paddle, steered by keys or a drag while [member input_blocked] is false.

class_name PlayerPaddle
extends Paddle

## Emitted when the player presses up, down or Sam himself while [member input_blocked] is true.
signal takeover_requested

## Emitted when the player clicks Sam's halo to let him play alone.
signal hand_back_requested

## What soul motes land on to be collected by the player.
@export var soul_catcher: SoulCatcher

## The area a press drags Sam from.
@export var drag_area: PaddleDragArea

## The halo over Sam's head.
@export var halo: HelpingHandHalo

## How far below a grounded Sam a drag must reach before he crouches, in pixels.
@export var drag_crouch_depth := 6.0

@export_group("Halo Click")
## How far a press on the halo may move and still be a click, in pixels.
@export var click_travel := 10.0

## Seconds a press on the halo may last and still be a click.
@export var click_seconds := 0.3

## Seconds after a click on the halo before a press on Sam takes over again.
@export var takeover_pause_seconds := 0.3

var _is_dragged := false
var _drag_grip_y := 0.0
var _halo_click: ClickGesture
var _seconds_since_hand_back := INF


func _ready() -> void:
	drag_area.pressed.connect(_on_drag_area_pressed)

	super()


## The smallest return angle off horizontal in degrees, lowered by the return angle upgrade.
func get_return_angle_floor_degrees() -> float:
	return maxf(super() - UpgradeManager.get_bonus(&"return_angle"), 0.0)


## True while the cursor is over Sam.
func is_hovered() -> bool:
	return drag_area.is_hovered()


## True while the player drags Sam, even with the cursor ahead of him.
func is_dragged() -> bool:
	return _is_dragged


## True while the cursor is over the lit halo, or has pressed it and may still click it.
func is_halo_in_reach() -> bool:
	if input_blocked:
		return false

	if _is_dragged:
		return _halo_click != null and _halo_click.is_click()

	return is_hovered() and halo.contains_point(PointerTracker.world_position(self))


## Steering in [code]-1..1[/code] that closes at most [param offset_y] in one [param step].
static func drag_direction(offset_y: float, step: float) -> float:
	if step <= 0.0:
		return 0.0

	return clampf(offset_y / step, -1.0, 1.0)


func _physics_move(delta: float) -> void:
	_seconds_since_hand_back += delta

	if input_blocked and _is_steering_just_pressed():
		takeover_requested.emit()

	_follow_drag(delta)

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
	# The second press of a double click on the halo would take Sam straight back.
	if _seconds_since_hand_back < takeover_pause_seconds:
		return

	# Only a press made while the player has Sam can hand him back.
	var is_on_halo: bool = not input_blocked and halo.contains_point(press_position)

	_halo_click = (
		ClickGesture.new(press_position, click_travel, click_seconds) if is_on_halo else null
	)

	if input_blocked:
		takeover_requested.emit()

	_is_dragged = true
	_drag_grip_y = press_position.y - global_position.y


func _follow_drag(delta: float) -> void:
	if not _is_dragged:
		return

	if _halo_click != null:
		_halo_click.advance(PointerTracker.world_position(self), delta)

	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return

	_is_dragged = false

	if _halo_click != null and _halo_click.is_click():
		_seconds_since_hand_back = 0.0

		hand_back_requested.emit()


# A key still held when Sam goes back to playing alone must not take over again.
func _is_steering_just_pressed() -> bool:
	return (
		Input.is_action_just_pressed(&"paddle_up") or Input.is_action_just_pressed(&"paddle_down")
	)


func _steering_direction(delta: float) -> float:
	if _is_dragged:
		return drag_direction(_drag_offset_y(), _paddle_speed * delta)

	return Input.get_axis(&"paddle_up", &"paddle_down")


# The grip keeps the first-pressed point under the touch, so Sam never jumps to centre on it.
func _drag_offset_y() -> float:
	var target_y: float = PointerTracker.world_position(self).y - _drag_grip_y

	return target_y - global_position.y
