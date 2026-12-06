class_name BallSlot
extends Control

## Raised on a left press over a slot showing a ball.
signal pressed(ball_key: String)

## Icon art is not part of BallDefinition (BallManager's boot path loads that eagerly for every owned item).
## The slot looks it up lazily by convention, only when it actually renders one.
const ICON_DIR: String = "res://assets/balls/"

## Shows the displayed ball's icon.
@export var icon: TextureRect

var _ball_key: String = ""
var _icon_hidden: bool = false


func _gui_input(event: InputEvent) -> void:
	var mouse_button: InputEventMouseButton = event as InputEventMouseButton

	if mouse_button == null or not mouse_button.pressed:
		return

	if mouse_button.button_index != MOUSE_BUTTON_LEFT or _ball_key.is_empty():
		return

	pressed.emit(_ball_key)


## Displays `ball_key`'s icon, or clears the slot when `ball_key` is empty.
func set_displayed_key(ball_key: String) -> void:
	_ball_key = ball_key
	_apply_icon()


## Hides the icon while the ball is held elsewhere, the slot still keeping its ball.
func set_icon_hidden(hid: bool) -> void:
	_icon_hidden = hid
	_apply_icon()


func _apply_icon() -> void:
	if _ball_key == "" or _icon_hidden:
		icon.texture = null

		return

	var path: String = ICON_DIR + BallKey.base_key(_ball_key) + ".png"
	icon.texture = load(path) if ResourceLoader.exists(path) else null
