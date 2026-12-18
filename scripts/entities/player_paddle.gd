class_name PlayerPaddle
extends Paddle

## Racket position while grounded-low, swapped in for crouch and low-hit animation states.
@export var low_anchor: Marker2D

## Racket position while grounded and upright, swapped in for the standing animations.
@export var mid_anchor: Marker2D

## What soul motes land on to be collected by the player.
@export var soul_catcher: SoulCatcher

var _default_racket_position: Vector2
var _low_states := [&"ready_grounded_low", &"swing_grounded_low"]
var _mid_states := [&"ready_grounded", &"swing_grounded"]


func _ready() -> void:
	_default_racket_position = racket_hitbox.position

	super()


## The smallest return angle off horizontal in degrees, lowered by the return angle upgrade.
func get_return_angle_floor_degrees() -> float:
	return maxf(super() - UpgradeManager.get_bonus(&"return_angle"), 0.0)


## Lowest and highest y offsets from the paddle centre its racket can strike at.
func get_racket_offset_bounds_y() -> Vector2:
	var default_offset: float = _default_racket_position.y
	var mid_offset: float = mid_anchor.position.y

	return Vector2(minf(default_offset, mid_offset), maxf(default_offset, mid_offset))


## Lowest and highest y offsets from the paddle centre its racket can strike at grounded.
func get_grounded_racket_offset_bounds_y() -> Vector2:
	var bounds: Vector2 = get_racket_offset_bounds_y()
	var low_offset: float = low_anchor.position.y

	return Vector2(minf(bounds.x, low_offset), maxf(bounds.y, low_offset))


## Where the racket rests in mid stance, so a ball at or below that height needs the low stance.
func low_stance_offset_y() -> float:
	return mid_anchor.position.y


func _physics_move(_delta: float) -> void:
	if input_blocked:
		return

	var direction := Input.get_axis(&"paddle_up", &"paddle_down")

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

	return Input.is_action_pressed(&"paddle_down")
