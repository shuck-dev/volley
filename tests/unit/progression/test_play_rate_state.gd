extends GutTest

const HALF_LIFE := 600.0

var _play_rate: PlayRateState


func before_each() -> void:
	_play_rate = PlayRateState.new()


func test_rate_favours_recent_play_when_earnings_rise() -> void:
	_play_rate.record_time(HALF_LIFE, HALF_LIFE)
	_play_rate.record_soul(600)
	_play_rate.record_time(HALF_LIFE, HALF_LIFE)
	_play_rate.record_soul(1800)

	# The older 600 soul and 600 seconds each count half.
	var weighted_average := (300.0 + 1800.0) / (300.0 + 600.0)

	assert_almost_eq(_play_rate.soul_per_second(), weighted_average, 0.001)


func test_rate_is_zero_when_nothing_was_played() -> void:
	assert_eq(_play_rate.soul_per_second(), 0.0)


func test_play_rate_counts_only_time_past_latest_save_when_clock_moved_back() -> void:
	var latest_save := 5000.0
	var seconds_past_latest := 200.0

	_play_rate.record_save(latest_save)
	_play_rate.record_save(latest_save - 3000.0)

	var counted_before_latest: float = _play_rate.seconds_since_save(latest_save - 1000.0)
	var counted_after_latest: float = _play_rate.seconds_since_save(
		latest_save + seconds_past_latest
	)

	assert_eq(counted_before_latest, 0.0)
	assert_eq(counted_after_latest, seconds_past_latest)


func test_measurements_survive_save_text() -> void:
	_play_rate.record_time(50.0, HALF_LIFE)
	_play_rate.record_soul(100)
	_play_rate.saved_at = 1700000000.0

	var saved: Dictionary = JSON.parse_string(JSON.stringify(_play_rate.to_save_dict()))
	var restored := PlayRateState.new()
	restored.apply_save_dict(saved)

	assert_eq(restored.soul_per_second(), 2.0)
	assert_eq(restored.saved_at, 1700000000.0)
