## Pays the player for the rallies that play out while the game is closed.

class_name PostSessionRewards
extends RefCounted

const _CONFIG: PostSessionConfig = preload("res://resources/post_session_config.tres")


## Plays out the rallies under way at the last save and adds their soul to the balance.
static func pay(has_partner: bool) -> void:
	var session: SessionState = SaveManager.session

	if not session.autoplay_on or session.rallies.is_empty() or session.flight_distance <= 0.0:
		return

	var soul: int = _play_out(session, has_partner)

	# Adding soul can save the game, so clearing first keeps the same rallies from paying twice.
	session.clear()
	EconomyManager.add_soul(soul)
	SaveManager.save()


## Hits the volley may still make, a whole new one once it is already at the personal best.
static func hits_left(personal_best: int, volley_count: int) -> int:
	if volley_count >= personal_best:
		return personal_best

	return personal_best - volley_count


static func _play_out(session: SessionState, has_partner: bool) -> int:
	var simulation := (
		PostSessionSimulation
		. new(
			_CONFIG,
			RandomNumberGenerator.new(),
			has_partner,
			session.flight_distance,
			UpgradeManager.get_bonus(UpgradeManager.MULTIPLIER_CAP_KEY),
			UpgradeManager.get_bonus(UpgradeManager.CONSOLIDATION_AMOUNT_KEY),
		)
	)

	var personal_best: int = SaveManager.records.personal_volley_best
	var seconds_closed: float = Time.get_unix_time_from_system() - session.saved_at

	return (
		simulation
		. play_out(
			_make_rallies(session, session.volley_count >= personal_best),
			seconds_closed,
			hits_left(personal_best, session.volley_count),
		)
	)


static func _make_rallies(session: SessionState, starts_fresh: bool) -> Array[BallRally]:
	var rallies: Array[BallRally] = []

	for ball_key: String in session.rallies:
		if not BallManager.is_owned_and_known(ball_key):
			continue

		var definition: BallDefinition = BallManager.get_item(ball_key)
		var rally := BallRally.new(definition.stats, definition.speed_tiers)

		if not starts_fresh:
			rally.apply_save_dict(session.rallies[ball_key])

		rallies.append(rally)

	return rallies
