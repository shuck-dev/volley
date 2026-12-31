## Pops a tag out of the scoreboard each time the player switches autoplay on or off.

class_name AutoplayIndicator
extends Node

## The tag that rises when autoplay switches.
@export var tag: BarTag

## The control the tag rises above.
@export var anchor: Control

var _autoplay_controller: AutoplayController


func _ready() -> void:
	_autoplay_controller.autoplay_toggled.connect(_on_autoplay_toggled)


## Takes the autoplay whose switch pops the tag, before this node is ready.
func setup(autoplay_controller: AutoplayController) -> void:
	assert(autoplay_controller != null)

	_autoplay_controller = autoplay_controller


func _on_autoplay_toggled(is_active: bool) -> void:
	tag.pop("Autoplay on" if is_active else "Autoplay off", anchor)
