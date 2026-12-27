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
	var seconds_paid: float = seconds_closed

	if not UpgradeManager.does_dog_refill_feeder():
		var loaded: Array[String] = BallManager.get_balls_in(Placement.Location.IN_FEEDER)

		seconds_paid = minf(seconds_closed, _CONFIG.longest_paid_seconds(loaded.size()))

		for ball_key: String in loaded.slice(0, _CONFIG.count_used(seconds_closed, loaded.size())):
			BallManager.activate(ball_key)

	var soul: int = roundi(play_rate.soul_per_second() * seconds_paid)

	# Adding soul can save the game, so moving the time first keeps an absence from paying twice.
	play_rate.record_save(now)
	EconomyManager.add_soul(soul)
	SaveManager.save()

	return soul
