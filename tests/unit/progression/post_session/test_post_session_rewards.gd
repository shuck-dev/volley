extends GutTest

const BALL_LIFE_SECONDS := 120.0
const SOUL_PER_BALL_LIFE := 60
const ONE_DAY_SECONDS := 86400.0

var _play_rate: PlayRateState


func before_each() -> void:
	_play_rate = PlayRateState.new()
	_play_rate.record_play(1, BALL_LIFE_SECONDS)
	_play_rate.record_soul(SOUL_PER_BALL_LIFE)


func test_each_ball_earns_for_one_ball_life_when_game_is_closed_longer() -> void:
	var balls := 2

	var soul := PostSessionRewards.calculate_soul(_play_rate, balls, ONE_DAY_SECONDS)

	assert_eq(soul, balls * SOUL_PER_BALL_LIFE)


func test_ball_earns_only_for_time_closed_when_game_reopens_within_ball_life() -> void:
	var soul := PostSessionRewards.calculate_soul(_play_rate, 1, 0.5 * BALL_LIFE_SECONDS)

	assert_eq(soul, 30)


func test_ball_earns_nothing_when_clock_was_moved_back() -> void:
	var soul := PostSessionRewards.calculate_soul(_play_rate, 1, -ONE_DAY_SECONDS)

	assert_eq(soul, 0)
