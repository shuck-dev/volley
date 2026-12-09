## Pops a tag out of the bar each time autoplay switches on or off.

extends Node

@export var court: Court

## The tag that rises out of the bar when autoplay switches.
@export var tag: BarTag

## The control the tag rises above.
@export var anchor: Control

var _is_active: bool = false


func _ready() -> void:
	court.auto_play_changed.connect(_on_auto_play_changed)


func _on_auto_play_changed(is_active: bool) -> void:
	if is_active == _is_active:
		return

	_is_active = is_active
	tag.pop("Autoplay on" if is_active else "Autoplay off", anchor)
