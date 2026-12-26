## Pays the player for the time the game was closed, at the rate they earned while it was open.

class_name PostSessionRewards
extends RefCounted

## Seconds autoplay is paid for with no ball loaded in the feeder.
const AUTOPLAY_SECONDS := 600.0

## Seconds each ball loaded in the feeder adds.
const LOADED_BALL_SECONDS := 600.0


## Adds the soul earned since the last save and empties the feeder of the balls it served.
static func pay() -> void:
	var play_rate: PlayRateState = SaveManager.play_rate

	if not UpgradeManager.is_owned(UpgradeManager.AUTOPLAY_KEY) or play_rate.saved_at <= 0.0:
		return

	var now: float = Time.get_unix_time_from_system()

	# A clock moved back reads as no time at all.
	var seconds_closed: float = maxf(now - play_rate.saved_at, 0.0)
	var seconds_paid: float = seconds_closed

	if not _has_whole_loop():
		var loaded: Array[String] = BallManager.get_balls_in(Placement.Location.IN_FEEDER)

		seconds_paid = minf(seconds_closed, longest_paid_seconds(loaded.size()))

		for ball_key: String in loaded.slice(0, count_served(seconds_closed, loaded.size())):
			BallManager.activate(ball_key)

	# Adding soul can save the game, so moving the time first keeps an absence from paying twice.
	play_rate.saved_at = now
	EconomyManager.add_soul(roundi(play_rate.soul_per_second() * seconds_paid))
	SaveManager.save()


## The most seconds paid for with [param loaded] balls in the feeder and no dog to refill it.
static func longest_paid_seconds(loaded: int) -> float:
	return AUTOPLAY_SECONDS + loaded * LOADED_BALL_SECONDS


## How many of the [param loaded] balls the feeder served, the first once autoplay's time ran out.
static func count_served(seconds_closed: float, loaded: int) -> int:
	var seconds_on_feeder: float = maxf(seconds_closed - AUTOPLAY_SECONDS, 0.0)

	return mini(ceili(seconds_on_feeder / LOADED_BALL_SECONDS), loaded)


# The dog refills the feeder, so play never stops and no ball is used up.
static func _has_whole_loop() -> bool:
	return (
		UpgradeManager.is_owned(UpgradeManager.FEEDER_KEY)
		and UpgradeManager.is_owned(UpgradeManager.FETCHER_DOG_KEY)
	)
