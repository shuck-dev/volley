class_name DraggableBehaviour
extends RefCounted

## Drags a control with the mouse.
## Its [method update] must run in [method Node._input] to track a release outside the control.

var _dragging: bool = false
var _drag_offset: Vector2 = Vector2.ZERO


## Starts a drag on a left button press, returning whether one started.
func try_start(control: Control, event: InputEvent) -> bool:
	if _dragging:
		return false

	var mouse_button := event as InputEventMouseButton

	if mouse_button == null:
		return false

	if mouse_button.button_index != MOUSE_BUTTON_LEFT or not mouse_button.pressed:
		return false

	_dragging = true
	_drag_offset = control.position - control.get_global_mouse_position()

	return true


## Moves the control with the mouse while dragging, returning whether the event was part of it.
func update(control: Control, event: InputEvent) -> bool:
	if not _dragging:
		return false

	if event is InputEventMouseMotion:
		control.position = control.get_global_mouse_position() + _drag_offset

		return true

	var mouse_button := event as InputEventMouseButton

	if mouse_button != null:
		if mouse_button.button_index == MOUSE_BUTTON_LEFT and not mouse_button.pressed:
			_dragging = false

			return true

	return false
