## Remembers the last pointer position, since a touch does not move the OS cursor.

extends Node

var _position := Vector2.ZERO
var _from_touch := false


func _input(event: InputEvent) -> void:
	# Godot emulates mouse events from the first touch alone, so a second touch never moves this.
	var pointer := event as InputEventMouse

	if pointer == null:
		return

	_position = pointer.position
	_from_touch = pointer.device == InputEvent.DEVICE_ID_EMULATION


## True while the latest pointer input was a touch.
func is_touch() -> bool:
	return _from_touch


## Last touch point in the viewport, held after it lifts, or [param fallback] after mouse input.
func viewport_position(fallback: Vector2) -> Vector2:
	if not _from_touch:
		return fallback

	return _position


## The pointer's position in [param item]'s world, touch included.
func world_position(item: CanvasItem) -> Vector2:
	var viewport_point: Vector2 = viewport_position(item.get_viewport().get_mouse_position())

	return item.get_canvas_transform().affine_inverse() * viewport_point


## The pointer's position in [param item]'s space, touch included.
func local_position(item: CanvasItem) -> Vector2:
	return item.get_global_transform().affine_inverse() * world_position(item)
