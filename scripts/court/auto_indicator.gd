## Pops a tag out of the scoreboard each time the player switches autoplay on or off.

extends Node

## The autoplay whose switch pops the tag.
@export var autoplay_controller: AutoplayController

## The tag that rises when autoplay switches.
@export var tag: BarTag

## The control the tag rises above.
@export var anchor: Control


func _ready() -> void:
	autoplay_controller.autoplay_toggled.connect(_on_autoplay_toggled)


func _on_autoplay_toggled(is_active: bool) -> void:
	tag.pop("Autoplay on" if is_active else "Autoplay off", anchor)
