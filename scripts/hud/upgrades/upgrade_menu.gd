## Opens and closes the full-screen upgrade view.

class_name UpgradeMenu
extends Control

## Opens the upgrade view.
@export var open_button: Button

## Closes the upgrade view.
@export var close_button: Button

## The full-screen upgrade view.
@export var screen: Control

## Shows the player's soul balance.
@export var soul_label: Label


func _ready() -> void:
	screen.visible = false

	open_button.pressed.connect(_on_open_pressed)
	close_button.pressed.connect(_on_close_pressed)
	EconomyManager.soul_balance_changed.connect(_show_soul)

	_show_soul(EconomyManager.get_soul_balance())


func _show_soul(balance: int) -> void:
	soul_label.text = str(balance)


func _on_open_pressed() -> void:
	screen.visible = true


func _on_close_pressed() -> void:
	screen.visible = false
