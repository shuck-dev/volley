## Tells a click from a drag by how far and how long a press has gone.

class_name ClickGesture
extends RefCounted

var _press_position: Vector2
var _travel_limit: float
var _seconds_limit: float
var _seconds_held := 0.0
var _is_click := true


func _init(press_position: Vector2, travel_limit: float, seconds_limit: float) -> void:
	_press_position = press_position
	_travel_limit = travel_limit
	_seconds_limit = seconds_limit


## Adds [param delta] seconds of holding with the pointer at [param pointer_position].
func advance(pointer_position: Vector2, delta: float) -> void:
	_seconds_held += delta

	if _seconds_held > _seconds_limit:
		_is_click = false

	if pointer_position.distance_to(_press_position) > _travel_limit:
		_is_click = false


## True until the press goes past either limit, and false from then on.
func is_click() -> bool:
	return _is_click
