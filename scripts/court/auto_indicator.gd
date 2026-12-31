## Pops a tag out of the scoreboard each time the player switches autoplay on or off.

extends Node

## The court whose autoplay switch pops the tag.
@export var court: Court

## The tag that rises when autoplay switches.
@export var tag: BarTag

## The control the tag rises above.
@export var anchor: Control


func _ready() -> void:
	court.auto_play_changed.connect(_on_auto_play_changed)


func _on_auto_play_changed(is_active: bool) -> void:
	tag.pop("Autoplay on" if is_active else "Autoplay off", anchor)
