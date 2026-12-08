class_name PopWrapper
extends PanelContainer

@export var inner_box: VBoxContainer
@export var pop_label: Label
@export var dock_button: Button

var _drag := DraggableBehaviour.new()


func _gui_input(event: InputEvent) -> void:
	if _drag.try_start(self, event):
		accept_event()


func _input(event: InputEvent) -> void:
	if _drag.update(self, event):
		get_viewport().set_input_as_handled()
