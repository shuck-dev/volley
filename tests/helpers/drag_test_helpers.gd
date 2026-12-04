class_name DragTestHelpers
extends RefCounted

## Drives a real mouse drag (press, move, release) for drag tests.
## This exercises the player's input path, not the controller's grab methods.


## Physics picking is what routes a real press to a live ball's GrabArea.
static func enable_picking(test: GutTest) -> void:
	test.get_viewport().physics_object_picking = true


## Presses at a position; a live ball there grabs through its GrabArea.
static func press_at(test: GutTest, position: Vector2) -> void:
	Input.parse_input_event(_button(position, true))

	# Flush so the grab's adopt reads the button as held, not already released.
	Input.flush_buffered_events()

	test.get_viewport().push_input(_button(position, true), true)

	await test.get_tree().physics_frame


static func move_to(test: GutTest, position: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = position
	motion.global_position = position

	# Also pins the viewport's mouse position, so a held ball's _process follows it.
	Input.parse_input_event(motion)
	Input.flush_buffered_events()

	test.get_viewport().push_input(motion, true)


## Releases at a position; the controller's input handler drops the held ball there.
static func release_at(test: GutTest, position: Vector2) -> void:
	move_to(test, position)

	test.get_viewport().push_input(_button(position, false), true)

	Input.parse_input_event(_button(position, false))
	Input.flush_buffered_events()

	await test.get_tree().process_frame


## A full gesture: press at `from`, move through to `to`, release there.
static func drag(test: GutTest, from: Vector2, to: Vector2) -> void:
	await press_at(test, from)
	move_to(test, to)

	await release_at(test, to)


static func _button(position: Vector2, pressed: bool) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = position
	event.global_position = position

	return event
