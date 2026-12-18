## One ball's approach to an AI paddle, and how the paddle reacts to it.

class_name PaddleApproach
extends RefCounted

var ball: Ball

var _reaction_frames: int
var _noise_offset: float
var _targets: Array[float] = []
var _oldest_index := 0
var _low_stance_claimed := false


func _init(approaching_ball: Ball, reaction_frames: int, noise_offset: float) -> void:
	ball = approaching_ball
	_reaction_frames = reaction_frames
	_noise_offset = noise_offset


## Takes this frame's target and returns the one from the reaction delay ago, or the first one seen.
func react_to(target_y: float) -> float:
	var noisy_target: float = target_y + _noise_offset

	if _reaction_frames <= 0:
		return noisy_target

	if _targets.is_empty():
		_targets.resize(_reaction_frames)
		_targets.fill(noisy_target)

	var delayed_target: float = _targets[_oldest_index]

	_targets[_oldest_index] = noisy_target
	_oldest_index = (_oldest_index + 1) % _reaction_frames

	return delayed_target


## Returns true the first time only, as a paddle drops into its low stance once an approach.
func claim_low_stance() -> bool:
	if _low_stance_claimed:
		return false

	_low_stance_claimed = true

	return true
