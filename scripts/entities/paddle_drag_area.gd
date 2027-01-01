## Emits [signal pressed] for a left press, unless a grabbable ball is under it.

class_name PaddleDragArea
extends Area2D

## Emitted with the world position of a press that should drag the paddle.
signal pressed(press_position: Vector2)

var _is_hovered := false


func _ready() -> void:
	input_event.connect(_on_input_event)
	mouse_entered.connect(func() -> void: _is_hovered = true)
	mouse_exited.connect(func() -> void: _is_hovered = false)


## True while the mouse is over this area.
func is_hovered() -> bool:
	return _is_hovered


func _on_input_event(_viewport: Node, event: InputEvent, _shape_index: int) -> void:
	var mouse_button := event as InputEventMouseButton

	if mouse_button == null or not mouse_button.pressed:
		return

	if mouse_button.button_index != MOUSE_BUTTON_LEFT:
		return

	var press_position: Vector2 = get_canvas_transform().affine_inverse() * mouse_button.position

	# Every pickable area under the press hears it, so a ball's grab would otherwise drag Sam too.
	if not GrabArea.pickable_at(get_world_2d(), press_position).is_empty():
		return

	pressed.emit(press_position)
