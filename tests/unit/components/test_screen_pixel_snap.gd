extends GutTest


func test_snapped_size_rounds_fractional_size_up_to_whole_screen_pixel() -> void:
	var half_scale_size := ScreenPixelSnap.snapped_size(Vector2(101, 51), 0.5)

	assert_eq(half_scale_size, Vector2(102, 52))


func test_snapped_size_leaves_whole_screen_pixel_size_unchanged() -> void:
	var whole_size := Vector2(380, 190)
	var half_scale_size := ScreenPixelSnap.snapped_size(whole_size, 0.5)
	var full_scale_size := ScreenPixelSnap.snapped_size(whole_size, 1.0)

	assert_eq(half_scale_size, whole_size)
	assert_eq(full_scale_size, whole_size)


func test_snapped_size_ignores_float_noise_below_tolerance() -> void:
	var size_with_float_noise := Vector2(100.005, 50.005)
	var snapped_size := ScreenPixelSnap.snapped_size(size_with_float_noise, 1.0)

	assert_eq(snapped_size, Vector2(100, 50))


func test_snapped_size_clamps_zero_scale_to_minimum() -> void:
	var snapped_size := ScreenPixelSnap.snapped_size(Vector2(10, 10), 0.0)

	assert_eq(snapped_size, Vector2(100, 100))


func test_position_offset_snaps_fractional_screen_position_to_whole_pixel() -> void:
	var fractional_to_screen := Transform2D(0.0, Vector2(10.4, 20.6))
	var offset := ScreenPixelSnap.position_offset(fractional_to_screen, Vector2(10.4, 20.6))

	assert_almost_eq(offset.x, -0.4, 0.0001)
	assert_almost_eq(offset.y, 0.4, 0.0001)


func test_position_offset_returns_zero_when_screen_position_is_already_whole_pixel() -> void:
	var whole_to_screen := Transform2D(0.0, Vector2(10.0, 20.0))
	var offset := ScreenPixelSnap.position_offset(whole_to_screen, Vector2(10.0, 20.0))

	assert_eq(offset, Vector2.ZERO)


func test_position_offset_scales_offset_by_inverse_screen_scale() -> void:
	var half_scale_to_screen := Transform2D(0.0, Vector2(0.5, 0.5), 0.0, Vector2.ZERO)
	var offset := ScreenPixelSnap.position_offset(half_scale_to_screen, Vector2(10.4, 20.6))

	assert_almost_eq(offset.x, -0.8, 0.0001)
	assert_almost_eq(offset.y, 0.8, 0.0001)


func test_position_offset_returns_zero_when_transform_is_singular() -> void:
	var singular_to_screen := Transform2D(0.0, Vector2.ZERO, 0.0, Vector2.ZERO)
	var offset := ScreenPixelSnap.position_offset(singular_to_screen, Vector2(10.4, 20.6))

	assert_eq(offset, Vector2.ZERO)


func test_position_offset_lands_fractional_local_point_on_whole_pixel() -> void:
	var to_screen := Transform2D(0.0, Vector2(3.0, 5.0), 0.0, Vector2.ZERO)
	var local_point := Vector2(1.7, 2.34)
	var screen_position := to_screen * local_point
	var offset := ScreenPixelSnap.position_offset(to_screen, screen_position)
	var snapped_screen_position := to_screen * (local_point + offset)

	assert_true(snapped_screen_position.is_equal_approx(Vector2(5.0, 12.0)))


func test_snapped_target_snaps_control_position_when_transform_is_translated() -> void:
	var fractional_to_screen := Transform2D(0.0, Vector2(10.4, 20.6))
	var control_position := Vector2(3.0, 4.0)
	var snapped_control := ScreenPixelSnap.snapped_target(
		fractional_to_screen, control_position, control_position
	)

	assert_almost_eq(snapped_control.x, 2.6, 0.0001)
	assert_almost_eq(snapped_control.y, 4.4, 0.0001)


func test_snapped_target_snaps_target_position_when_transform_is_translated() -> void:
	var fractional_to_screen := Transform2D(0.0, Vector2(10.4, 20.6))
	var control_position := Vector2(3.0, 4.0)
	var target_position := Vector2(40.0, 4.0)
	var snapped_target_position := ScreenPixelSnap.snapped_target(
		fractional_to_screen, control_position, target_position
	)

	assert_almost_eq(snapped_target_position.x, 39.6, 0.0001)
	assert_almost_eq(snapped_target_position.y, 4.4, 0.0001)


func test_snapped_target_leaves_whole_pixel_target_unchanged() -> void:
	var whole_to_screen := Transform2D(0.0, Vector2(10.0, 20.0))
	var snapped_target := ScreenPixelSnap.snapped_target(
		whole_to_screen, Vector2(2.0, 3.0), Vector2(5.0, 3.0)
	)

	assert_eq(snapped_target, Vector2(5.0, 3.0))


func test_snapped_target_snaps_scaled_target() -> void:
	var half_scale_to_screen := Transform2D(0.0, Vector2(0.5, 0.5), 0.0, Vector2.ZERO)
	var target_position := Vector2(10.4, 20.6)
	var snapped_target := ScreenPixelSnap.snapped_target(
		half_scale_to_screen, Vector2.ZERO, target_position
	)

	assert_almost_eq(snapped_target.x, 10.0, 0.0001)
	assert_almost_eq(snapped_target.y, 20.0, 0.0001)


func test_snapped_target_snaps_through_parent_transform() -> void:
	var parent_transform := Transform2D(0.0, Vector2(2.0, 2.0), 0.0, Vector2(5.0, 7.0))
	var control_position := Vector2(10.0, 10.0)
	var parent_to_screen := parent_transform * Transform2D(0.0, control_position)
	var target_position := Vector2(13.3, 10.2)
	var snapped_target := ScreenPixelSnap.snapped_target(
		parent_to_screen, control_position, target_position
	)

	assert_almost_eq(snapped_target.x, 13.5, 0.0001)
	assert_almost_eq(snapped_target.y, 10.0, 0.0001)
