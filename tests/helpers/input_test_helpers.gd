class_name InputTestHelpers
extends RefCounted

## Drives real mouse input through Input, delivered once and in the order a player's mouse is.
## Positions are in viewport space while events carry window space, as an OS mouse's do.

## In-window, and clear of every fixture, so a restored mouse leaves picking live.
const PARK_POSITION: Vector2 = Vector2(1, 1)

static var _held_keys: Array[Key] = []


## Turns on physics picking and hides GUT's output panel, which otherwise takes the press.
## Restores all input state when the test ends, so a failure cannot leave a button or key held.
static func use_real_input(test: GutTest) -> void:
	var viewport: Viewport = test.get_viewport()
	var previous_picking: bool = viewport.physics_object_picking
	var previous_canvas_transform: Transform2D = viewport.canvas_transform
	var gut_layer: CanvasLayer = viewport.find_child("GutLayer", true, false)
	viewport.physics_object_picking = true

	if gut_layer != null:
		gut_layer.visible = false

	var restore: Callable = func() -> void:
		for held_key: Key in _held_keys.duplicate():
			release_key(held_key)

		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_send(_mouse_button_event(PARK_POSITION, false))

		_send(_mouse_motion_event(PARK_POSITION))
		viewport.canvas_transform = previous_canvas_transform
		viewport.physics_object_picking = previous_picking

		if gut_layer != null:
			gut_layer.visible = true

	test.add_child_autofree(BallTestHelpers.RestoreOnFree.new(restore))


## Where a world point sits on screen, through the viewport's canvas transform.
static func screen_position_of(test: GutTest, world_position: Vector2) -> Vector2:
	return test.get_viewport().canvas_transform * world_position


## Presses at a screen position and returns once picking has grabbed any ball under it.
## The first physics frame lets a newly spawned ball's GrabArea register before the press.
static func press_at(test: GutTest, screen_position: Vector2) -> void:
	await test.get_tree().physics_frame

	move_to(screen_position)
	_send(_mouse_button_event(screen_position, true))

	await test.get_tree().process_frame


## Moves the mouse, so a held ball follows it.
static func move_to(screen_position: Vector2) -> void:
	_send(_mouse_motion_event(screen_position))


## Releases at a screen position, where the controller's input handler drops the held ball.
static func release_at(test: GutTest, screen_position: Vector2) -> void:
	move_to(screen_position)
	_send(_mouse_button_event(screen_position, false))

	await test.get_tree().process_frame


## Presses and releases in place, as a click on a button or control.
static func click_at(test: GutTest, screen_position: Vector2) -> void:
	await press_at(test, screen_position)

	await release_at(test, screen_position)


## Turns the mouse wheel one step at a screen position, up or down by [param wheel_button].
## Sends the press alone, as a wheel step has no release.
static func scroll_at(test: GutTest, screen_position: Vector2, wheel_button: MouseButton) -> void:
	await test.get_tree().physics_frame

	move_to(screen_position)
	_send(_mouse_button_event(screen_position, true, wheel_button))

	await test.get_tree().process_frame


## A full gesture that presses at [param from_screen], carries to [param to_screen], then releases.
static func drag(test: GutTest, from_screen: Vector2, to_screen: Vector2) -> void:
	await press_at(test, from_screen)

	await release_at(test, to_screen)


## Grabs a live ball where it sits and releases it at a screen position.
static func drag_ball(test: GutTest, ball: Ball, to_screen: Vector2) -> void:
	await drag(test, screen_position_of(test, ball.global_position), to_screen)


## Holds a key down, by its physical position on the keyboard, as the input map binds it.
static func press_key(physical_keycode: Key) -> void:
	_held_keys.append(physical_keycode)
	_send_key(physical_keycode, true)


## Lets a held key go.
static func release_key(physical_keycode: Key) -> void:
	_held_keys.erase(physical_keycode)
	_send_key(physical_keycode, false)


## Holds a key for a span of physics frames, then lets it go.
static func hold_key(test: GutTest, physical_keycode: Key, physics_frames: int) -> void:
	press_key(physical_keycode)

	for frame in physics_frames:
		await test.get_tree().physics_frame

	release_key(physical_keycode)


static func _send_key(physical_keycode: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = physical_keycode
	event.keycode = physical_keycode
	event.pressed = pressed

	Input.parse_input_event(event)
	Input.flush_buffered_events()


static func _send(event: InputEventMouse) -> void:
	var window_transform: Transform2D = Engine.get_main_loop().root.get_final_transform()
	event.position = window_transform * event.position
	event.global_position = event.position
	Input.parse_input_event(event)
	Input.flush_buffered_events()


static func _mouse_motion_event(screen_position: Vector2) -> InputEventMouseMotion:
	var motion := InputEventMouseMotion.new()
	motion.position = screen_position
	motion.global_position = screen_position

	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT

	return motion


static func _mouse_button_event(
	screen_position: Vector2, pressed: bool, button: MouseButton = MOUSE_BUTTON_LEFT
) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	event.position = screen_position
	event.global_position = screen_position

	return event
