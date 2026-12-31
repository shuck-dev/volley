## The area a ball must overlap to be struck.

class_name RacketHitbox
extends Area2D

const LOW_STATES: Array[StringName] = [&"ready_grounded_low", &"swing_grounded_low"]
const MID_STATES: Array[StringName] = [&"ready_grounded", &"swing_grounded"]

## The hitbox's rectangle shape.
@export var collision: CollisionShape2D

## Where the racket is held while crouched.
@export var low_anchor: Marker2D

## Where the racket is held while standing.
@export var mid_anchor: Marker2D

var _shape: RectangleShape2D
var _airborne_position: Vector2


func _ready() -> void:
	_shape = collision.shape as RectangleShape2D
	_airborne_position = position


## Moves to where the racket is held in the animation state [param state].
func hold_for(state: StringName) -> void:
	if state in LOW_STATES:
		position = low_anchor.position
	elif state in MID_STATES:
		position = mid_anchor.position
	else:
		position = _airborne_position


## Returns half the hitbox's height in pixels, zero when it has no shape.
func get_half_height() -> float:
	if _shape != null:
		return _shape.size.y * 0.5

	return 0.0


## Lowest and highest y offsets from the paddle centre the racket is held at while airborne.
func get_airborne_offset_bounds_y() -> Vector2:
	return Vector2(_airborne_position.y, _airborne_position.y)


## Lowest and highest y offsets from the paddle centre the racket is held at while grounded.
func get_grounded_offset_bounds_y() -> Vector2:
	var mid_offset: float = mid_anchor.position.y
	var low_offset: float = low_anchor.position.y

	return Vector2(minf(mid_offset, low_offset), maxf(mid_offset, low_offset))
