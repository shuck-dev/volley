## Plays rallies out under the live rally rules, on data alone, for time the game was closed.

class_name PostSessionSimulation
extends RefCounted

var _config: PostSessionConfig
var _random: RandomNumberGenerator
var _has_partner: bool
var _cap_bonus: float
var _consolidation_bonus: float


func _init(
	config: PostSessionConfig,
	random: RandomNumberGenerator,
	has_partner: bool,
	cap_bonus: float,
	consolidation_bonus: float,
) -> void:
	_config = config
	_random = random
	_has_partner = has_partner
	_cap_bonus = cap_bonus
	_consolidation_bonus = consolidation_bonus


## Soul paid by [param rally] until Sam misses, [param seconds] pass or [param hits_left] run out.
func play_out(rally: BallRally, seconds: float, hits_left: int) -> int:
	var soul := 0
	var seconds_left := seconds - _seconds_from_far_side(rally)

	while seconds_left >= 0.0 and hits_left > 0 and not _is_missed(rally):
		soul += _hit(rally)
		hits_left -= 1
		seconds_left -= _seconds_from_far_side(rally)

		# A ball that gets past the partner comes back off the wall, so the rally goes on unhit.
		if _has_partner and seconds_left >= 0.0 and hits_left > 0 and not _is_missed(rally):
			soul += _hit(rally)
			hits_left -= 1

		seconds_left -= _seconds_from_far_side(rally)

	return soul


func _hit(rally: BallRally) -> int:
	if rally.hit(_cap_bonus):
		return rally.pay_out(_consolidation_bonus)

	return 0


func _is_missed(rally: BallRally) -> bool:
	return _random.randf() < _config.miss_rate(rally.pace.current_tier)


func _seconds_from_far_side(rally: BallRally) -> float:
	return _config.far_side_distance(_has_partner) / rally.pace.speed
