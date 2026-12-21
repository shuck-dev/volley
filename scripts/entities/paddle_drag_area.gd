## A press area around Sam that starts dragging him, giving way to a grabbable ball under the press.

class_name PaddleDragArea
extends Area2D

## Emitted on a press that should drag Sam, with its world position.
signal pressed(press_position: Vector2)


func _ready() -> void:
	input_event.connect(_on_input_event)


func _on_input_event(_viewport: Node, event: InputEvent, _shape_index: int) -> void:
	var mouse_button := event as InputEventMouseButton

	if mouse_button == null or not mouse_button.pressed:
		return

	if mouse_button.button_index != MOUSE_BUTTON_LEFT:
		return

	var press_position: Vector2 = get_canvas_transform().affine_inverse() * mouse_button.position

	if _is_ball_under(press_position):
		return

	pressed.emit(press_position)


# Every pickable area under the press hears it, so a ball's grab would otherwise drag Sam too.
func _is_ball_under(press_position: Vector2) -> bool:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = press_position
	query.collide_with_areas = true
	query.collide_with_bodies = false

	for hit: Dictionary in get_world_2d().direct_space_state.intersect_point(query):
		var collider: Object = hit["collider"]
		var grab_area := collider as GrabArea

		if grab_area != null and grab_area.input_pickable:
			return true

	return false
