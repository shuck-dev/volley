## Dev tab with a switch that records a playtest to a CSV file and shows where it is written.

class_name DevPlaytestPanel
extends VBoxContainer

const PATH_LABEL_WIDTH := 400
const NO_FILE_TEXT := "No recording yet"
const OPEN_FAILED_TEXT := "Could not open a file under user://playtest"

## Writes the playtest CSV.
@export var recorder: PlaytestRecorder

var _checkbox: CheckBox
var _path_label: Label


func _ready() -> void:
	_checkbox = CheckBox.new()
	_checkbox.text = "Record playtest"
	_checkbox.focus_mode = Control.FOCUS_NONE
	_checkbox.toggled.connect(_on_recording_toggled)

	add_child(_checkbox)

	_path_label = Label.new()
	_path_label.text = NO_FILE_TEXT
	_path_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_path_label.custom_minimum_size.x = PATH_LABEL_WIDTH

	add_child(_path_label)


func _on_recording_toggled(pressed: bool) -> void:
	if not pressed:
		recorder.stop()

		return

	var path := recorder.start()

	if path == "":
		_checkbox.set_pressed_no_signal(false)
		_path_label.text = OPEN_FAILED_TEXT

		return

	_path_label.text = path
