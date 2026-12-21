## Remembers the last pointer position from mouse or finger input for touch screens.

extends Node

var _position := Vector2.ZERO
var _from_touch := false


func _input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch

	if touch != null:
		_remember(touch.position, true)

		return

	var drag := event as InputEventScreenDrag

	if drag != null:
		_remember(drag.position, true)

		return

	var pointer := event as InputEventMouse

	if pointer == null:
		return

	_remember(pointer.position, pointer.device == InputEvent.DEVICE_ID_EMULATION)


## Viewport pointer position from the last finger event, or [param fallback] after mouse input.
func viewport_position(fallback: Vector2) -> Vector2:
	if not _from_touch:
		return fallback

	return _position


## World position for the last finger event through [param canvas_transform], or [param fallback].
func world_position(canvas_transform: Transform2D, fallback: Vector2) -> Vector2:
	if not _from_touch:
		return fallback

	return canvas_transform.affine_inverse() * _position


func _remember(pointer_position: Vector2, from_touch: bool) -> void:
	_position = pointer_position
	_from_touch = from_touch
