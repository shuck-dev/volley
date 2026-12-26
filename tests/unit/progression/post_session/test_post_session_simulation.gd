extends GutTest

const NO_BONUS := 0.0
const ONE_DAY_SECONDS := 86400.0
const FLIGHT_DISTANCE := 1300.0
const HITS_LEFT := 40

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

	var soul := _make_simulation(true).play_out([_make_rally()], ONE_DAY_SECONDS, HITS_LEFT)

	assert_gt(soul, 0)
	assert_eq(soul, live_soul)


func test_rally_ends_when_sam_misses() -> void:
	# A rally that outlived its first miss would have time to reach a payout.
	_config.miss_rates = [0.5]

	var soul := _make_simulation(false).play_out([_make_rally()], ONE_DAY_SECONDS, HITS_LEFT)

	assert_eq(soul, 0)


func test_sam_hits_twice_in_four_flights_when_playing_against_wall() -> void:
	var rally := _make_rally()
	var four_flights_seconds := 2.0 * _two_flights_seconds(rally)

	_make_simulation(false).play_out([rally], four_flights_seconds, HITS_LEFT)

	assert_eq(rally.accumulated_soul, 2.0)


func test_partner_hits_ball_sam_returns() -> void:
	var rally := _make_rally()

	_make_simulation(true).play_out([rally], _two_flights_seconds(rally), HITS_LEFT)

	assert_eq(rally.accumulated_soul, 2.0)


func test_balls_share_hits_left_in_turn() -> void:
	var first_rally := _make_rally()
	var second_rally := _make_rally()

	_make_simulation(true).play_out([first_rally, second_rally], ONE_DAY_SECONDS, 6)

	assert_eq(first_rally.accumulated_soul, 3.0)
	assert_eq(second_rally.accumulated_soul, 3.0)


func _make_simulation(has_partner: bool) -> PostSessionSimulation:
	var random := RandomNumberGenerator.new()
	random.seed = 1

	return PostSessionSimulation.new(
		_config, random, has_partner, FLIGHT_DISTANCE, NO_BONUS, NO_BONUS
	)


func _make_rally() -> BallRally:
	return BallRally.new(BaseBallStats.new(), GameRules.SPEED_TIERS)


func _two_flights_seconds(rally: BallRally) -> float:
	return 2.0 * FLIGHT_DISTANCE / rally.pace.speed
