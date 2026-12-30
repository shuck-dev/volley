## Remembers where the pointer last was, since a touch leaves the desktop OS cursor where it was.

extends Node

# Godot's own InputEvent.DEVICE_ID_INTERNAL, which scripts cannot read.
const ENGINE_DEVICE_ID: int = -2

var _position := Vector2.ZERO
var _from_touch := false


func _input(event: InputEvent) -> void:
	# Godot emulates mouse events from the first touch alone, so a second touch never moves this.
	var pointer := event as InputEventMouse

	if pointer == null:
		return

	# A changed cursor shape makes the engine send a mouse move, which would end a touch.
	if pointer.device == ENGINE_DEVICE_ID:
		return

	_position = pointer.position
	_from_touch = pointer.device == InputEvent.DEVICE_ID_EMULATION


## True while the latest pointer input came from a touch, which cannot hover before it presses.
func is_touch() -> bool:
	return _from_touch


## Last touch point in the viewport, held after it lifts, or [param fallback] after mouse input.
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
