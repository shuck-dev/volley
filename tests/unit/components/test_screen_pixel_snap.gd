extends GutTest


func test_snapped_size_rounds_up_to_whole_screen_pixel(
	row: Variant = use_parameters(
		(
			ParameterFactory
			. named_parameters(
				["local_size", "screen_scale", "expected"],
				[
					[Vector2(101, 51), 0.5, Vector2(102, 52)],  # rounds up
					[Vector2(380, 190), 0.5, Vector2(380, 190)],  # whole at half scale
					[Vector2(380, 190), 1.0, Vector2(380, 190)],  # whole at full scale
					[Vector2(100.005, 50.005), 1.0, Vector2(100, 50)],  # float noise
					[Vector2(10, 10), 0.0, Vector2(100, 100)],  # zero-scale clamp
				]
			)
		)
	)
) -> void:
	assert_eq(ScreenPixelSnap.snapped_size(row.local_size, row.screen_scale), row.expected)


func test_position_offset_snaps_screen_position_through_transform(
	row: Variant = use_parameters(
		(
			ParameterFactory
			. named_parameters(
				["to_screen", "screen_position", "expected"],
				[
					[
						Transform2D(0.0, Vector2.ZERO, 0.0, Vector2.ZERO),
						Vector2(10.4, 20.6),
						Vector2.ZERO
					],  # singular
					[
						Transform2D(0.0, Vector2(10.4, 20.6)),
						Vector2(10.4, 20.6),
						Vector2(-0.4, 0.4)
					],  # fractional origin
					[Transform2D(0.0, Vector2(10.0, 20.0)), Vector2(10.0, 20.0), Vector2.ZERO],  # whole origin
					[
						Transform2D(0.0, Vector2(0.5, 0.5), 0.0, Vector2.ZERO),
						Vector2(10.4, 20.6),
						Vector2(-0.8, 0.8)
					],  # scaled
				]
			)
		)
	)
) -> void:
	var offset := ScreenPixelSnap.position_offset(row.to_screen, row.screen_position)

	assert_almost_eq(offset.x, row.expected.x, 0.0001)
	assert_almost_eq(offset.y, row.expected.y, 0.0001)


func test_position_offset_lands_fractional_local_point_on_whole_pixel() -> void:
	var to_screen := Transform2D(0.0, Vector2(3.0, 5.0), 0.0, Vector2.ZERO)
	var local_point := Vector2(1.7, 2.34)
	var screen_position := to_screen * local_point
	var offset := ScreenPixelSnap.position_offset(to_screen, screen_position)
	var snapped_screen := to_screen * (local_point + offset)

	assert_true(snapped_screen.is_equal_approx(Vector2(5.0, 12.0)))


func test_snapped_target_snaps_control_and_offset_position() -> void:
	var to_screen := Transform2D(0.0, Vector2(10.4, 20.6))
	var control_snapped := ScreenPixelSnap.snapped_target(
		to_screen, Vector2(3.0, 4.0), Vector2(3.0, 4.0)
	)
	var offset_snapped := ScreenPixelSnap.snapped_target(
		to_screen, Vector2(3.0, 4.0), Vector2(40.0, 4.0)
	)
	var whole_snapped := ScreenPixelSnap.snapped_target(
		Transform2D(0.0, Vector2(10.0, 20.0)), Vector2(2.0, 3.0), Vector2(5.0, 3.0)
	)

	assert_almost_eq(control_snapped.x, 2.6, 0.0001)
	assert_almost_eq(control_snapped.y, 4.4, 0.0001)
	assert_almost_eq(offset_snapped.x, 39.6, 0.0001)
	assert_almost_eq(offset_snapped.y, 4.4, 0.0001)
	assert_eq(whole_snapped, Vector2(5.0, 3.0))


func test_snapped_target_snaps_scaled_and_non_identity_parent_transform() -> void:
	var scaled_to_screen := Transform2D(0.0, Vector2(0.5, 0.5), 0.0, Vector2.ZERO)
	var scaled_snapped := ScreenPixelSnap.snapped_target(
		scaled_to_screen, Vector2.ZERO, Vector2(10.4, 20.6)
	)
	var parent_transform := Transform2D(0.0, Vector2(2.0, 2.0), 0.0, Vector2(5.0, 7.0))
	var control_position := Vector2(10.0, 10.0)
	var parent_to_screen := parent_transform * Transform2D(0.0, control_position)
	var parent_snapped := ScreenPixelSnap.snapped_target(
		parent_to_screen, control_position, Vector2(13.3, 10.2)
	)

	assert_almost_eq(scaled_snapped.x, 10.0, 0.0001)
	assert_almost_eq(scaled_snapped.y, 20.0, 0.0001)
	assert_almost_eq(parent_snapped.x, 13.5, 0.0001)
	assert_almost_eq(parent_snapped.y, 10.0, 0.0001)
