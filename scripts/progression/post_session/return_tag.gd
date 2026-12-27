## Pops a tag out of the bar when the game opens, saying what the player earned while it was closed.

class_name ReturnTag
extends Node

## The tag that rises with the message.
@export var tag: BarTag

## The control the tag rises above.
@export var anchor: Control


func _ready() -> void:
	if ProgressionManager.soul_earned_while_closed <= 0:
		return

	# Containers place their children at the end of the frame, so the bar has no position yet.
	get_tree().process_frame.connect(_pop, CONNECT_ONE_SHOT)


## Returns the line for the soul earned.
static func describe_soul(soul: int) -> String:
	return "+%s soul while you were away" % _with_thousands_commas(soul)


## Returns the line for the balls still loaded in the feeder.
static func describe_feeder(ball_count: int) -> String:
	if ball_count == 0:
		return "The feeder is empty"

	return "%d %s left in the feeder" % [ball_count, "ball" if ball_count == 1 else "balls"]


func _pop() -> void:
	var lines: Array[String] = [describe_soul(ProgressionManager.soul_earned_while_closed)]

	if UpgradeManager.is_owned(UpgradeManager.FEEDER_KEY):
		lines.append(describe_feeder(BallManager.get_balls_in(Placement.Location.IN_FEEDER).size()))

	tag.pop("\n".join(lines), anchor)


static func _with_thousands_commas(number: int) -> String:
	var digits := str(number)
	var comma_index := digits.length() - 3

	while comma_index > 0:
		digits = digits.insert(comma_index, ",")
		comma_index -= 3

	return digits
