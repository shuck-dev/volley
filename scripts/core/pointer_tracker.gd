## Remembers where the pointer last was, since a finger leaves the desktop OS cursor where it was.

extends Node

var _position := Vector2.ZERO
var _from_touch := false


func _input(event: InputEvent) -> void:
	# Godot emulates mouse events from the first finger alone, so a second finger never moves this.
	var pointer := event as InputEventMouse

	if pointer == null:
		return

	_position = pointer.position
	_from_touch = pointer.device == InputEvent.DEVICE_ID_EMULATION


## True while the latest pointer input came from a finger, which cannot hover before it presses.
func is_touch() -> bool:
	return _from_touch


## Last finger point in the viewport, held after it lifts, or [param fallback] after mouse input.
func viewport_position(fallback: Vector2) -> Vector2:
	if not _from_touch:
		return fallback

	return _position


## Pointer position in [param item]'s world, as [method CanvasItem.get_global_mouse_position] gives.
func world_position(item: CanvasItem) -> Vector2:
	var viewport_point: Vector2 = viewport_position(item.get_viewport().get_mouse_position())

	return item.get_canvas_transform().affine_inverse() * viewport_point


## Pointer position in [param item]'s space, as [method CanvasItem.get_local_mouse_position] gives.
func local_position(item: CanvasItem) -> Vector2:
	return item.get_global_transform().affine_inverse() * world_position(item)
