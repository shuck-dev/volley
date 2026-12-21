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


## Last finger point in the viewport, held after it lifts, or [param fallback] after mouse input.
func viewport_position(fallback: Vector2) -> Vector2:
	if not _from_touch:
		return fallback

	return _position


## World position for the last finger event through [param canvas_transform], or [param fallback].
func world_position(canvas_transform: Transform2D, fallback: Vector2) -> Vector2:
	if not _from_touch:
		return fallback

	return canvas_transform.affine_inverse() * _position
