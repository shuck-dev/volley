extends GutTest

var consolidation_cases: Array = (
	ParameterFactory
	. named_parameters(
		["consolidation_level"],
		[
			[0],
			[2],
		]
	)
)

var _handler: TierRewardHandler


func before_each() -> void:
	BallTestHelpers.use_autoloads(self, [BallTestHelpers.make_ball_item("ball_alpha")])

	_handler = TierRewardHandler.new()
	_handler.burst_delay = 0.0

	add_child_autofree(_handler)

	watch_signals(_handler)


func test_tier_reward_handler_announces_banked_soul_times_consolidation_before_resetting_it(
	row = use_parameters(consolidation_cases)
) -> void:
	var ball := BallTestHelpers.put_ball_in_play("ball_alpha", Vector2.ZERO)
	var banked_soul := 12.6

	SaveManager.upgrades.levels[UpgradeManager.CONSOLIDATION_AMOUNT_KEY] = row.consolidation_level
	ball.accumulated_soul = banked_soul

	await _handler.on_tier_advanced(ball, 1)

	var levels := UpgradeManager.definitions[UpgradeManager.CONSOLIDATION_AMOUNT_KEY].levels
	var bonus: float = (
		levels[row.consolidation_level - 1].value if row.consolidation_level > 0 else 0.0
	)
	var expected_payout := roundi(banked_soul * (ball.get_stats().consolidation_multiplier + bonus))

	assert_signal_emitted_with_parameters(
		_handler, "payout_computed", [ball, banked_soul, expected_payout]
	)
	assert_eq(ball.accumulated_soul, 0.0)


func test_tier_reward_handler_announces_nothing_when_ball_is_missing() -> void:
	await _handler.on_tier_advanced(null, 1)

	assert_signal_not_emitted(_handler, "payout_computed")
