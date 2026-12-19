extends GutTest


func test_surface_counts_speed_into_it(
	row: Variant = use_parameters(
		(
			ParameterFactory
			. named_parameters(
				["ball_velocity", "facing", "speed"],
				[
					[Vector2(0.0, 500.0), Vector2.UP, 500.0],  # falling straight onto the floor
					[Vector2(300.0, 400.0), Vector2.UP, 400.0],  # falling at an angle
					[Vector2(0.0, -500.0), Vector2.UP, 0.0],  # rising away from the floor
					[Vector2(600.0, 0.0), Vector2.LEFT, 600.0],  # flying into the right wall
					[Vector2(0.0, 500.0), Vector2(0.0, -4.0), 500.0],  # facing given at any length
				]
			)
		)
	)
) -> void:
	assert_almost_eq(CourtSurface.speed_into(row.ball_velocity, row.facing), row.speed, 0.001)
