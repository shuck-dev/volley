## One ball's approach to an AI paddle, and whether the paddle has dropped low for it.

class_name PaddleApproach
extends RefCounted

var ball: Ball

var _low_stance_claimed := false


func _init(approaching_ball: Ball) -> void:
	ball = approaching_ball


## Returns true the first time only, as a paddle drops into its low stance once an approach.
func claim_low_stance() -> bool:
	if _low_stance_claimed:
		return false

	_low_stance_claimed = true

	return true
