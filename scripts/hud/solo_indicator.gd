## Pops a tag out of the scoreboard each time Sam changes between playing alone and being helped.

class_name SoloIndicator
extends Node

## The tag that rises when who plays Sam changes.
@export var tag: BarTag

## The control the tag rises above.
@export var anchor: Control

var _solo_controller: SoloController


func _ready() -> void:
	_solo_controller.solo_toggled.connect(_on_solo_toggled)


## Takes what plays Sam alone, before this node is ready.
func setup(solo_controller: SoloController) -> void:
	assert(solo_controller != null)

	_solo_controller = solo_controller


func _on_solo_toggled(is_alone: bool) -> void:
	tag.pop("Helping Hand off" if is_alone else "Helping Hand on", anchor)
