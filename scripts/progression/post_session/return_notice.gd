## Says in a tag what the player earned while the game was closed, when they earned any.

class_name ReturnNotice
extends Node

## The tag that rises with the message.
@export var tag: BarTag

## The control the tag rises above.
@export var anchor: Control

## Seconds after the game opens before the tag rises, so the HUD is laid out and the rise is seen.
@export var delay_seconds: float = 0.5


func _ready() -> void:
	if ProgressionManager.soul_earned_while_closed > 0:
		get_tree().create_timer(delay_seconds).timeout.connect(_pop)


func _pop() -> void:
	tag.pop("+%d soul while you were away" % ProgressionManager.soul_earned_while_closed, anchor)
