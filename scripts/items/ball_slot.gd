## A ball shown as its icon, which the player presses to pick up or buy it.

class_name BallSlot
extends Control

## Emitted when the player left-presses a slot showing a ball.
signal pressed(ball_key: String)

## Icon art loads on demand from this folder, keeping the boot path to the definitions.
const ICON_DIR: String = "res://assets/balls/"

## The displayed ball's icon.
@export var icon: TextureRect

var _ball_key: String = ""
var _icon_hidden: bool = false
var _is_locked: bool = false


func _gui_input(event: InputEvent) -> void:
	var mouse_button: InputEventMouseButton = event as InputEventMouseButton

	if mouse_button == null or not mouse_button.pressed:
		return

	if mouse_button.button_index != MOUSE_BUTTON_LEFT or _ball_key.is_empty():
		return

	pressed.emit(_ball_key)


## Displays [param ball_key]'s icon, or clears the slot when [param ball_key] is empty.
func set_displayed_key(ball_key: String) -> void:
	_ball_key = ball_key
	_apply_icon()


## Hides the icon while the ball is held elsewhere, the slot still keeping its ball.
func set_icon_hidden(is_hidden: bool) -> void:
	_icon_hidden = is_hidden
	_apply_icon()


## Marks the shown ball as one the player cannot take yet, so the cursor offers no grab.
func set_locked(is_locked: bool) -> void:
	_is_locked = is_locked
	_apply_icon()


## The icon art for [param ball_key]'s kind, or null when it has none.
static func icon_for(ball_key: String) -> Texture2D:
	var path: String = ICON_DIR + BallKey.base_key(ball_key) + ".png"

	return load(path) if ResourceLoader.exists(path) else null


func _apply_icon() -> void:
	var is_shown: bool = not _ball_key.is_empty() and not _icon_hidden

	icon.texture = icon_for(_ball_key) if is_shown else null

	mouse_default_cursor_shape = (
		Control.CURSOR_POINTING_HAND if is_shown and not _is_locked else Control.CURSOR_ARROW
	)
