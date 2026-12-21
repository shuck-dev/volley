extends GutTest

const PointerTrackerScript: GDScript = preload("res://scripts/core/pointer_tracker.gd")
const FALLBACK: Vector2 = Vector2(1, 1)
const FIRST_FINGER: Vector2 = Vector2(200, 120)
const SECOND_FINGER: Vector2 = Vector2(600, 300)

var _tracker: Node


func before_each() -> void:
	_tracker = autofree(PointerTrackerScript.new())


func test_tracker_reports_finger_point_after_finger_lifts() -> void:
	_tracker._input(_mouse_motion(FIRST_FINGER, InputEvent.DEVICE_ID_EMULATION))
	_tracker._input(_mouse_release(FIRST_FINGER, InputEvent.DEVICE_ID_EMULATION))

	assert_eq(_tracker.viewport_position(FALLBACK), FIRST_FINGER)


func test_tracker_reports_fallback_when_mouse_moves_after_finger() -> void:
	_tracker._input(_mouse_motion(FIRST_FINGER, InputEvent.DEVICE_ID_EMULATION))
	_tracker._input(_mouse_motion(SECOND_FINGER, 0))

	assert_eq(_tracker.viewport_position(FALLBACK), FALLBACK)


func test_tracker_ignores_second_finger_drag() -> void:
	var second_finger_drag := InputEventScreenDrag.new()
	second_finger_drag.index = 1
	second_finger_drag.position = SECOND_FINGER

	_tracker._input(_mouse_motion(FIRST_FINGER, InputEvent.DEVICE_ID_EMULATION))
	_tracker._input(second_finger_drag)

	assert_eq(_tracker.viewport_position(FALLBACK), FIRST_FINGER)


func _mouse_motion(position: Vector2, device: int) -> InputEventMouseMotion:
	var motion := InputEventMouseMotion.new()
	motion.position = position
	motion.device = device

	return motion


func _mouse_release(position: Vector2, device: int) -> InputEventMouseButton:
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = position
	release.device = device

	return release
