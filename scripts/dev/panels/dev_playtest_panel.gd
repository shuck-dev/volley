## Dev tab with a switch that records a playtest to a CSV file and shows where it is written.

class_name DevPlaytestPanel
extends VBoxContainer

const PATH_LABEL_WIDTH := 400
const NO_FILE_TEXT := "No recording yet"
const OPEN_FAILED_TEXT := "Could not open a file under user://playtest"

@export var recorder: PlaytestRecorder

var _path_label: Label
var _drag := DraggableBehaviour.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	add_theme_constant_override("separation", 2)

	var checkbox := CheckBox.new()
	checkbox.text = "Record playtest"
	checkbox.button_pressed = false
	checkbox.focus_mode = Control.FOCUS_NONE
	checkbox.toggled.connect(_on_recording_toggled.bind(checkbox))

	add_child(checkbox)

	_path_label = Label.new()
	_path_label.text = NO_FILE_TEXT
	_path_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_path_label.custom_minimum_size.x = PATH_LABEL_WIDTH

	add_child(_path_label)


func _gui_input(event: InputEvent) -> void:
	if _drag.try_start(self, event):
		accept_event()


func _input(event: InputEvent) -> void:
	if _drag.update(self, event):
		get_viewport().set_input_as_handled()


func _on_recording_toggled(pressed: bool, checkbox: CheckBox) -> void:
	if not pressed:
		recorder.stop()

		return

	var path := recorder.start()

	if path == "":
		checkbox.set_pressed_no_signal(false)
		_path_label.text = OPEN_FAILED_TEXT

		return

	_path_label.text = path
