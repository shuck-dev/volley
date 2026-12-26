extends GutTest

const NO_BONUS := 0.0

var _stats: BaseBallStats
var _rally: BallRally


func before_each() -> void:
	_stats = BaseBallStats.new()
	_rally = BallRally.new(_stats, GameRules.SPEED_TIERS)


func test_payout_includes_soul_from_hit_that_crosses_tier() -> void:
	var hits := 1

	while not _rally.hit(NO_BONUS):
		hits += 1

	var payout := _rally.pay_out(NO_BONUS)

	assert_eq(payout, hits, "each hit of a first tier banks one soul")


func test_hit_banks_more_soul_after_payout() -> void:
	_rally.pay_out(NO_BONUS)

	_rally.hit(NO_BONUS)

	assert_eq(_rally.accumulated_soul, 2.0)


func test_hit_banks_capped_soul_when_multiplier_exceeds_cap() -> void:
	var cap_bonus := 5.0
	_stats.soul_per_hit_cap = 10.0
	_rally.soul_multiplier = 40.0

	_rally.hit(cap_bonus)

	assert_eq(_rally.accumulated_soul, 15.0)


func test_payout_adds_consolidation_bonus_to_ball_multiplier() -> void:
	var consolidation_bonus := 0.5
	_stats.consolidation_multiplier = 2.0
	_rally.accumulated_soul = 10.0

	var payout := _rally.pay_out(consolidation_bonus)

	assert_eq(payout, 25)


func test_miss_returns_rally_to_start() -> void:
	var starting_speed := _rally.pace.speed

	while not _rally.hit(NO_BONUS):
		pass

	_rally.pay_out(NO_BONUS)
	_rally.hit(NO_BONUS)

	_rally.miss()

	assert_eq(_rally.accumulated_soul, 0.0)
	assert_eq(_rally.soul_multiplier, 1.0)
	assert_eq(_rally.pace.current_tier, 0)
	assert_eq(_rally.pace.speed, starting_speed)
