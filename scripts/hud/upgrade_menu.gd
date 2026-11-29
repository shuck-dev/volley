class_name UpgradeMenu
extends Control

@export var open_button: Button
@export var close_button: Button
@export var panel: Control


func _ready() -> void:
	panel.visible = false
	open_button.pressed.connect(_on_open_pressed)
	close_button.pressed.connect(_on_close_pressed)


func _on_open_pressed() -> void:
	panel.visible = true


func _on_close_pressed() -> void:
	panel.visible = false
