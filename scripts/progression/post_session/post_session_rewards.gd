## Pays the player for the time the game was closed, at the rate live autoplay earned.

class_name PostSessionRewards
extends RefCounted


## Adds the soul earned since the last save to the balance.
static func pay() -> void:
	var session: SessionState = SaveManager.session

	# Autoplay takes over when the game closes, so owning it is enough.
	if not UpgradeManager.is_owned(UpgradeManager.AUTOPLAY_KEY) or session.balls_in_play <= 0:
		return

	var seconds_closed: float = Time.get_unix_time_from_system() - session.saved_at
	var soul: int = calculate_soul(SaveManager.play_rate, session.balls_in_play, seconds_closed)

	# Adding soul can save the game, so clearing first keeps the same balls from paying twice.
	session.clear()
	EconomyManager.add_soul(soul)
	SaveManager.save()


## Soul from [param balls] that each play for one ball life, or until [param seconds_closed] pass.
static func calculate_soul(play_rate: PlayRateState, balls: int, seconds_closed: float) -> int:
	var seconds_played: float = clampf(seconds_closed, 0.0, play_rate.ball_life_seconds())

	return roundi(balls * seconds_played * play_rate.soul_per_ball_second())
