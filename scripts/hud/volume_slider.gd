## A slider that sets one volume as it moves and keeps it in the settings file.

class_name VolumeSlider
extends HSlider

## The settings key of the volume this slider sets, such as [code]master_volume[/code].
@export var volume_key: String

var _dragging := false


func _ready() -> void:
	# Taking the stored value before connecting keeps the first read from writing the file back.
	value = Settings.get_volume(volume_key)
	value_changed.connect(_on_value_changed)
	drag_started.connect(_on_drag_started)
	drag_ended.connect(_on_drag_ended)


func _on_value_changed(new_value: float) -> void:
	# A drag is heard live but saved once, when it ends.
	if _dragging:
		Settings.preview_volume(volume_key, new_value)

		return

	Settings.set_volume(volume_key, new_value)


func _on_drag_started() -> void:
	_dragging = true


func _on_drag_ended(value_changed: bool) -> void:
	_dragging = false

	if value_changed:
		Settings.set_volume(volume_key, value)
