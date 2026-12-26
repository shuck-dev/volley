extends GutTest

var _play_rate: PlayRateState


func before_each() -> void:
	_play_rate = PlayRateState.new()


func test_soul_rate_is_shared_by_every_ball_in_play() -> void:
	_play_rate.record_play(2, 10.0)
	_play_rate.record_soul(40)

	assert_eq(_play_rate.soul_per_ball_second(), 2.0)


func test_soul_rate_favours_recent_play_when_earnings_rise() -> void:
	_play_rate.record_play(1, PlayRateState.SOUL_HALF_LIFE_SECONDS)
	_play_rate.record_soul(600)
	_play_rate.record_play(1, PlayRateState.SOUL_HALF_LIFE_SECONDS)
	_play_rate.record_soul(1800)

	# The older 600 soul and 600 seconds each count half.
	var weighted_average := (300.0 + 1800.0) / (300.0 + 600.0)

	assert_almost_eq(_play_rate.soul_per_ball_second(), weighted_average, 0.001)


func test_soul_rate_is_zero_when_nothing_was_played() -> void:
	assert_eq(_play_rate.soul_per_ball_second(), 0.0)


func test_ball_life_is_average_time_between_misses() -> void:
	for _miss in 3:
		_play_rate.record_play(1, 50.0)
		_play_rate.record_miss()

	assert_almost_eq(_play_rate.ball_life_seconds(), 50.0, 0.01)


func test_ball_life_favours_latest_ball_when_it_lasted_longer() -> void:
	_play_rate.record_play(1, 10.0)
	_play_rate.record_miss()
	_play_rate.record_play(1, 100.0)
	_play_rate.record_miss()

	var plain_average := 55.0

	assert_gt(_play_rate.ball_life_seconds(), plain_average + 1.0)


func test_ball_life_is_all_time_played_when_no_ball_was_missed() -> void:
	_play_rate.record_play(1, 30.0)
	_play_rate.record_play(1, 30.0)

	assert_eq(_play_rate.ball_life_seconds(), 60.0)


func test_measurements_survive_save_text() -> void:
	_play_rate.record_play(1, 50.0)
	_play_rate.record_soul(100)
	_play_rate.record_miss()

	var saved: Dictionary = JSON.parse_string(JSON.stringify(_play_rate.to_save_dict()))
	var restored := PlayRateState.new()
	restored.apply_save_dict(saved)

	assert_eq(restored.soul_per_ball_second(), _play_rate.soul_per_ball_second())
	assert_eq(restored.ball_life_seconds(), _play_rate.ball_life_seconds())
