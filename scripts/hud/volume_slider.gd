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


func _notification(what: int) -> void:
	# The slider drops its grab on these without a drag_ended, so a held drag is saved here.
	if what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_EXIT_TREE:
		_save_held_drag()


func _on_value_changed(new_value: float) -> void:
	# A drag is heard live but saved once, when it ends.
	if _dragging:
		Settings.preview_volume(volume_key, new_value)

		return

	Settings.set_volume(volume_key, new_value)


func _on_drag_started() -> void:
	_dragging = true


func _on_drag_ended(moved: bool) -> void:
	_dragging = false

	if moved:
		Settings.set_volume(volume_key, value)


func _save_held_drag() -> void:
	if not _dragging:
		return

	_dragging = false
	Settings.set_volume(volume_key, value)
