## The area a ball must overlap to be struck.

class_name RacketHitbox
extends Area2D

## The hitbox's rectangle shape.
@export var collision: CollisionShape2D

var _shape: RectangleShape2D


func _ready() -> void:
	_shape = collision.shape as RectangleShape2D


## Returns half the hitbox's height in pixels, zero when it has no shape.
func get_half_height() -> float:
	if _shape != null:
		return _shape.size.y * 0.5

	return 0.0
