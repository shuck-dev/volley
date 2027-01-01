## Pays the player for the time the game was closed, at the rate they earned while it was open.

class_name PostSessionRewards
extends RefCounted

const _CONFIG: PostSessionConfig = preload("res://resources/post_session_config.tres")


## Pays for the time since the latest save, returning the soul paid.
static func pay() -> int:
	var play_rate: PlayRateState = SaveManager.play_rate

	if not UpgradeManager.is_owned(UpgradeManager.AUTOPLAY_KEY) or not play_rate.has_saved():
		return 0

	var now: float = Time.get_unix_time_from_system()
	var seconds_closed: float = play_rate.seconds_since_save(now)

	play_rate.record_save(now)

	if not _CONFIG.is_paid_break(seconds_closed):
		return 0

	var seconds_paid: float = seconds_closed

	if not UpgradeManager.does_dog_refill_feeder():
		var loaded: Array[String] = BallManager.get_balls_in(Placement.Location.IN_FEEDER)
		var in_play: Array[String] = BallManager.get_balls_in(Placement.Location.ON_COURT)
		var longest_paid: float = _CONFIG.longest_paid_seconds(loaded.size())

		var prediction := AbsencePrediction.new(
			play_rate.misses, minf(seconds_closed, longest_paid), in_play.size(), loaded.size()
		)

		seconds_paid = prediction.seconds_played

		_leave_balls(in_play + loaded.slice(0, prediction.loaded_used), prediction.misses)

	var soul: int = roundi(play_rate.soul_per_second() * seconds_paid)

	EconomyManager.add_soul(soul)

	return soul


# Balls already in play come before the ones the feeder served, so the misses fall on them first.
static func _leave_balls(played: Array[String], misses: int) -> void:
	for index in played.size():
		if index < misses:
			BallManager.mark_loose_in_venue(played[index])
		else:
			BallManager.activate(played[index])
