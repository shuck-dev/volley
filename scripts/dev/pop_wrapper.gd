## The draggable window a popped out dev panel sits in.

class_name PopWrapper
extends PanelContainer

## Holds the title bar and the popped out panel.
@export var inner_box: VBoxContainer

## Shows the popped out panel's title.
@export var pop_label: Label

## Docks the panel again when pressed.
@export var dock_button: Button

var _drag := DraggableBehaviour.new()


func _gui_input(event: InputEvent) -> void:
	if _drag.try_start(self, event):
		accept_event()


func _input(event: InputEvent) -> void:
	if _drag.update(self, event):
		get_viewport().set_input_as_handled()
