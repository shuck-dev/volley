extends GutTest

var hit_cap_cases: Array = (
	ParameterFactory
	. named_parameters(
		["cap_upgrade_level", "extra_cap"],
		[
			[0, 0.0],  # no upgrade: the base cap
			[1, 5.0],  # first Multiplier Cap level raises the cap
		]
	)
)


func before_each() -> void:
	BallTestHelpers.use_autoloads(self, [BallTestHelpers.make_ball_item("ball_alpha")])


func test_ball_banks_at_most_per_hit_cap_when_multiplier_is_higher(
	row = use_parameters(hit_cap_cases)
) -> void:
	SaveManager.upgrades.levels[UpgradeManager.MULTIPLIER_CAP_KEY] = row.cap_upgrade_level

	var ball := BallTestHelpers.put_ball_in_play("ball_alpha", Vector2.ZERO)
	ball.stats = BaseBallStats.new()
	ball.soul_multiplier = ball.stats.soul_per_hit_cap + 100.0

	ball.hit()

	assert_eq(ball.accumulated_soul, ball.stats.soul_per_hit_cap + row.extra_cap)
