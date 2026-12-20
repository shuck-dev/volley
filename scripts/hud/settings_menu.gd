## The cog in the top-right corner and the settings panel it opens and closes.

class_name SettingsMenu
extends Control

@export var cog_button: Button

## The panel the cog shows and hides.
@export var panel: Control


func _ready() -> void:
	panel.visible = false

	cog_button.pressed.connect(_on_cog_pressed)


func _unhandled_input(event: InputEvent) -> void:
	if panel.visible and event.is_action_pressed(&"ui_cancel"):
		panel.visible = false
		get_viewport().set_input_as_handled()


func _on_cog_pressed() -> void:
	panel.visible = not panel.visible
