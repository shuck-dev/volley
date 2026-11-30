class_name UpgradeMenu
extends Control

@export var open_button: Button
@export var close_button: Button

## The full-screen upgrade view, hidden until the open button is pressed.
@export var screen: Control

@export var soul_label: Label
@export var soul_mote: UiSoulMote


func _ready() -> void:
	screen.visible = false

	open_button.pressed.connect(_on_open_pressed)
	close_button.pressed.connect(_on_close_pressed)
	BallManager.soul_balance_changed.connect(_show_soul)

	_show_soul(BallManager.get_soul_balance())


func _show_soul(balance: int) -> void:
	soul_label.text = str(balance)
	soul_mote.show_amount(balance)


func _on_open_pressed() -> void:
	screen.visible = true


func _on_close_pressed() -> void:
	screen.visible = false
