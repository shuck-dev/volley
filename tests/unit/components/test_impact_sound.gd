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
