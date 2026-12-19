extends GutTest

const ALL_GENTLE := 900.0
const ALL_HARD := 1600.0


func test_impact_hardness_rises_with_speed(
	row: Variant = use_parameters(
		(
			ParameterFactory
			. named_parameters(
				["speed", "hardness"],
				[
					[620.0, 0.0],  # below the blend
					[1250.0, 0.5],  # halfway through the blend
					[2000.0, 1.0],  # above the blend
				]
			)
		)
	)
) -> void:
	assert_almost_eq(ImpactSound.hardness_at(row.speed, ALL_GENTLE, ALL_HARD), row.hardness, 0.001)


func test_impact_hardness_steps_when_blend_has_no_width() -> void:
	assert_eq(ImpactSound.hardness_at(899.0, ALL_GENTLE, ALL_GENTLE), 0.0)
	assert_eq(ImpactSound.hardness_at(900.0, ALL_GENTLE, ALL_GENTLE), 1.0)


func test_impact_blends_takes_at_level_loudness_when_both_sets_play() -> void:
	var volumes := ImpactSound.take_volumes(0.5, true, -18.0)

	assert_almost_eq(volumes.length(), db_to_linear(-9.0), 0.001)
	assert_almost_eq(volumes.x, volumes.y, 0.001)


func test_impact_plays_hard_takes_alone_when_it_has_no_gentle_takes(
	row: Variant = use_parameters(
		(
			ParameterFactory
			. named_parameters(
				["hardness", "hard_volume"],
				[
					[0.0, db_to_linear(-18.0)],  # gentlest
					[1.0, 1.0],  # hardest, at full volume
				]
			)
		)
	)
) -> void:
	var volumes := ImpactSound.take_volumes(row.hardness, false, -18.0)

	assert_eq(volumes.x, 0.0)
	assert_almost_eq(volumes.y, row.hard_volume, 0.001)
