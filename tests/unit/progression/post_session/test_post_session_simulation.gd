extends GutTest

const NO_BONUS := 0.0
const ONE_DAY_SECONDS := 86400.0
const FLIGHT_DISTANCE := 1300.0
const HITS_LEFT := 40
const PERSONAL_BEST := 3
const SERVE_INTERVAL := 10.0

var _config: PostSessionConfig


func before_each() -> void:
	_config = PostSessionConfig.new()
	_config.miss_rates = [0.0]


func test_rally_pays_what_same_hits_pay_live() -> void:
	var live_rally := _make_rally()
	var live_soul := 0

	for _hit in HITS_LEFT:
		if live_rally.hit(NO_BONUS):
			live_soul += live_rally.pay_out(NO_BONUS)

	var soul := _make_simulation(true).play_out(
		[_make_rally()], _make_feeder([]), ONE_DAY_SECONDS, HITS_LEFT
	)

	assert_gt(soul, 0)
	assert_eq(soul, live_soul)


func test_rally_ends_when_sam_misses() -> void:
	# A rally that outlived its first miss would have time to reach a payout.
	_config.miss_rates = [0.5]

	var soul := _make_simulation(false).play_out(
		[_make_rally()], _make_feeder([]), ONE_DAY_SECONDS, HITS_LEFT
	)

	assert_eq(soul, 0)


func test_sam_hits_twice_in_four_flights_when_playing_against_wall() -> void:
	var rally := _make_rally()
	var four_flights_seconds := 2.0 * _two_flights_seconds(rally)

	_make_simulation(false).play_out([rally], _make_feeder([]), four_flights_seconds, HITS_LEFT)

	assert_eq(rally.accumulated_soul, 2.0)


func test_partner_hits_ball_sam_returns() -> void:
	var rally := _make_rally()
	var two_flights_seconds := _two_flights_seconds(rally)

	_make_simulation(true).play_out([rally], _make_feeder([]), two_flights_seconds, HITS_LEFT)

	assert_eq(rally.accumulated_soul, 2.0)


func test_balls_share_hits_left_in_turn() -> void:
	var first_rally := _make_rally()
	var second_rally := _make_rally()

	_make_simulation(true).play_out(
		[first_rally, second_rally], _make_feeder([]), ONE_DAY_SECONDS, 6
	)

	assert_eq(first_rally.accumulated_soul, 3.0)
	assert_eq(second_rally.accumulated_soul, 3.0)


func test_volley_runs_to_personal_best_when_serve_finds_no_ball_in_play() -> void:
	var first_rally := _make_rally()
	var second_rally := _make_rally()
	var feeder := _make_feeder([first_rally, second_rally])

	_make_simulation(true).play_out([], feeder, ONE_DAY_SECONDS, HITS_LEFT)

	assert_eq(first_rally.accumulated_soul, 3.0)
	assert_eq(second_rally.accumulated_soul, 3.0)


func test_feeder_keeps_ball_when_time_runs_out_before_its_serve() -> void:
	# Sam misses every ball, so only the countdown holds the next serve back.
	_config.miss_rates = [1.0]

	var feeder := _make_feeder([_make_rally(), _make_rally(), _make_rally()])

	_make_simulation(true).play_out([], feeder, 1.5 * SERVE_INTERVAL, HITS_LEFT)

	assert_eq(feeder.served_count, 2)


func test_feeder_holds_serve_when_sam_is_at_capacity() -> void:
	var feeder := _make_feeder([_make_rally()])

	_make_simulation(true).play_out([_make_rally()], feeder, 2.0 * SERVE_INTERVAL, 1000)

	assert_eq(feeder.served_count, 0)


func test_feeder_restarts_countdown_when_miss_releases_held_serve() -> void:
	_config.miss_rates = [1.0]

	var rally := _make_rally()
	var miss_seconds := 0.5 * _two_flights_seconds(rally)
	var feeder := _make_feeder([_make_rally(), _make_rally()])

	_make_simulation(true).play_out([rally], feeder, SERVE_INTERVAL + 0.5 * miss_seconds, HITS_LEFT)

	assert_eq(feeder.served_count, 1)


func _make_simulation(has_partner: bool) -> PostSessionSimulation:
	var random := RandomNumberGenerator.new()
	random.seed = 1

	return PostSessionSimulation.new(
		_config, random, has_partner, FLIGHT_DISTANCE, NO_BONUS, NO_BONUS, PERSONAL_BEST
	)


func _make_feeder(loaded: Array[BallRally]) -> PostSessionFeeder:
	return PostSessionFeeder.new(loaded, SERVE_INTERVAL, 0.0, NO_BONUS)


func _make_rally() -> BallRally:
	return BallRally.new(BaseBallStats.new(), GameRules.SPEED_TIERS)


func _two_flights_seconds(rally: BallRally) -> float:
	return 2.0 * FLIGHT_DISTANCE / rally.pace.speed
