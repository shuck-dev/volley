## Says in a tag what the player earned while the game was closed, when they earned any.

class_name ReturnNotice
extends Node

## The tag that rises with the message.
@export var tag: BarTag

## The control the tag rises above.
@export var anchor: Control

## Seconds after the game opens before the tag rises, so the bar is laid out and the rise is seen.
@export var delay_seconds: float = 0.5


func _ready() -> void:
	if ProgressionManager.soul_earned_while_closed > 0:
		get_tree().create_timer(delay_seconds).timeout.connect(_pop)


## Returns the tag's words for [param soul].
static func describe_soul(soul: int) -> String:
	return "+%d soul while you were away" % soul


## Returns the tag's words for the balls still loaded in the feeder.
static func describe_feeder(ball_count: int) -> String:
	if ball_count == 0:
		return "The feeder is empty"

	return "%d %s left in the feeder" % [ball_count, "ball" if ball_count == 1 else "balls"]


func _pop() -> void:
	var lines: Array[String] = [describe_soul(ProgressionManager.soul_earned_while_closed)]

	if UpgradeManager.is_owned(UpgradeManager.FEEDER_KEY):
		lines.append(describe_feeder(BallManager.get_balls_in(Placement.Location.IN_FEEDER).size()))

	tag.pop("\n".join(lines), anchor)
