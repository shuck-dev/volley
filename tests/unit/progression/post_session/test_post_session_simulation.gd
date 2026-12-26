extends GutTest

const NO_BONUS := 0.0
const ONE_DAY_SECONDS := 86400.0

var _config: PostSessionConfig


func before_each() -> void:
	_config = PostSessionConfig.new()
	_config.miss_rates = [0.0]


func test_rally_pays_what_same_hits_pay_live() -> void:
	var hits := 40
	var live_rally := _make_rally()
	var live_soul := 0

	for _hit in hits:
		if live_rally.hit(NO_BONUS):
			live_soul += live_rally.pay_out(NO_BONUS)

	var soul := _simulate(true).play_out(_make_rally(), ONE_DAY_SECONDS, hits)

	assert_gt(soul, 0)
	assert_eq(soul, live_soul)


func test_rally_ends_when_sam_misses() -> void:
	var rally := _make_rally()

	_config.miss_rates = [1.0]
	_simulate(true).play_out(rally, ONE_DAY_SECONDS, 40)

	assert_eq(rally.accumulated_soul, 0.0)


func test_rally_ends_when_time_runs_out() -> void:
	var rally := _make_rally()
	var seconds_for_one_hit := _config.wall_distance / rally.pace.speed

	_simulate(false).play_out(rally, seconds_for_one_hit, 40)

	assert_eq(rally.accumulated_soul, 1.0)


func _simulate(has_partner: bool) -> PostSessionSimulation:
	var random := RandomNumberGenerator.new()
	random.seed = 1

	return PostSessionSimulation.new(_config, random, has_partner, NO_BONUS, NO_BONUS)


func _make_rally() -> BallRally:
	return BallRally.new(BaseBallStats.new(), GameRules.SPEED_TIERS)
