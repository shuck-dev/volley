## Plays the game on for the time it was closed and applies what came of it.

class_name PostSessionRewards
extends RefCounted

const _CONFIG: PostSessionConfig = preload("res://resources/post_session_config.tres")


## Plays on from the last save, adds the soul earned and puts the served balls on the court.
static func pay() -> void:
	var session: SessionState = SaveManager.session
	var loaded_keys: Array[String] = _loaded_keys(session)
	var has_balls: bool = not session.rallies.is_empty() or not loaded_keys.is_empty()

	if not session.autoplay_enabled or not has_balls or session.flight_distance <= 0.0:
		return

	var feeder: PostSessionFeeder = _make_feeder(session, loaded_keys)
	var soul: int = _play_out(session, feeder)

	# Adding soul can save the game, so clearing first keeps the same rallies from paying twice.
	session.clear()

	for ball_key: String in loaded_keys.slice(0, feeder.served_count):
		BallManager.activate(ball_key)

	EconomyManager.add_soul(soul)
	SaveManager.save()


## Hits the volley may still make, a whole new one once it is already at the personal best.
static func hits_left(personal_best: int, volley_count: int) -> int:
	if volley_count >= personal_best:
		return personal_best

	return personal_best - volley_count


static func _loaded_keys(session: SessionState) -> Array[String]:
	# A save from before the feeder served between sessions has no interval, though it may hold balls.
	if session.serve_interval <= 0.0:
		return []

	return BallManager.get_balls_in(Placement.Location.IN_FEEDER)


static func _make_feeder(session: SessionState, loaded_keys: Array[String]) -> PostSessionFeeder:
	var loaded: Array[BallRally] = []

	for ball_key in loaded_keys:
		loaded.append(_make_rally(ball_key))

	return PostSessionFeeder.new(
		loaded,
		session.serve_interval,
		session.seconds_to_serve,
		UpgradeManager.get_bonus(UpgradeManager.BALL_LEVITATION_KEY)
	)


static func _play_out(session: SessionState, feeder: PostSessionFeeder) -> int:
	var personal_best: int = SaveManager.records.personal_volley_best

	var simulation := (
		PostSessionSimulation
		. new(
			_CONFIG,
			RandomNumberGenerator.new(),
			session.has_partner,
			session.flight_distance,
			UpgradeManager.get_bonus(UpgradeManager.MULTIPLIER_CAP_KEY),
			UpgradeManager.get_bonus(UpgradeManager.CONSOLIDATION_AMOUNT_KEY),
			personal_best,
		)
	)

	var seconds_closed: float = Time.get_unix_time_from_system() - session.saved_at

	return (
		simulation
		. play_out(
			_rallies_under_way(session, session.volley_count >= personal_best),
			feeder,
			seconds_closed,
			hits_left(personal_best, session.volley_count),
		)
	)


static func _rallies_under_way(session: SessionState, starts_fresh: bool) -> Array[BallRally]:
	var rallies: Array[BallRally] = []

	for ball_key: String in session.rallies:
		if not BallManager.is_owned_and_known(ball_key):
			continue

		var rally: BallRally = _make_rally(ball_key)

		if not starts_fresh:
			rally.apply_save_dict(session.rallies[ball_key])

		rallies.append(rally)

	return rallies


static func _make_rally(ball_key: String) -> BallRally:
	var definition: BallDefinition = BallManager.get_item(ball_key)

	return BallRally.new(definition.stats, definition.speed_tiers)
