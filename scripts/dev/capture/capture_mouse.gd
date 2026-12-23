## Synthetic mouse input on a window, for the pointer moves and clicks a capture stages.
## Sent events take canvas positions, so they land in the same place at every window size.

class_name CaptureMouse
extends RefCounted


## Warps the system pointer to where the window's camera currently draws [param world_position].
static func warp_to_world(window: Window, world_position: Vector2) -> void:
	warp_to_canvas(window, window.get_canvas_transform() * world_position)


## Warps the system pointer to [param canvas_position], scaled to the window's size.
static func warp_to_canvas(window: Window, canvas_position: Vector2) -> void:
	window.warp_mouse(canvas_position)


## Sends a pointer move to a canvas position, dragging if the left button is down.
static func send_motion(window: Window, canvas_position: Vector2) -> void:
	var motion := InputEventMouseMotion.new()

	motion.position = canvas_position

	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT

	_send(window, motion)


## Presses or releases the left button at a canvas position.
static func send_button(window: Window, canvas_position: Vector2, is_pressed: bool) -> void:
	var button := InputEventMouseButton.new()

	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = is_pressed
	button.position = canvas_position

	_send(window, button)


static func _send(window: Window, event: InputEventMouse) -> void:
	event.position = window.get_final_transform() * event.position
	event.global_position = event.position

	Input.parse_input_event(event)
	Input.flush_buffered_events()
