## A slider that sets one volume as it moves and keeps it in the settings file.

class_name VolumeSlider
extends HSlider

## The settings key of the volume this slider sets, such as [code]master_volume[/code].
@export var volume_key: String


func _ready() -> void:
	# Taking the stored value before connecting keeps the first read from writing the file back.
	value = Settings.get_volume(volume_key)
	value_changed.connect(_on_value_changed)


func _on_value_changed(new_value: float) -> void:
	Settings.set_volume(volume_key, new_value)
