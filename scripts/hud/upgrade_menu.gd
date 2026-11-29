class_name UpgradeMenu
extends Control

@export var open_button: Button
@export var close_button: Button

## The full-screen upgrade view, hidden until the open button is pressed.
@export var screen: Control

@export var soul_label: Label

var _ball_manager: BallManager


func _ready() -> void:
	if _ball_manager == null:
		_ball_manager = BallManager

	screen.visible = false

	open_button.pressed.connect(_on_open_pressed)
	close_button.pressed.connect(_on_close_pressed)
	_ball_manager.soul_balance_changed.connect(_show_soul)

	_show_soul(_ball_manager.get_soul_balance())


func _show_soul(balance: int) -> void:
	soul_label.text = str(balance)


func _on_open_pressed() -> void:
	screen.visible = true


func _on_close_pressed() -> void:
	screen.visible = false
