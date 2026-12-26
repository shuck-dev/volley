extends GutTest


func test_snapped_size_rounds_up_to_whole_screen_pixel() -> void:
	var fractional_size := Vector2(101, 51)
	var rounded_half_scale_size := ScreenPixelSnap.snapped_size(fractional_size, 0.5)
	var whole_size := Vector2(380, 190)
	var whole_half_scale_size := ScreenPixelSnap.snapped_size(whole_size, 0.5)
	var whole_full_scale_size := ScreenPixelSnap.snapped_size(whole_size, 1.0)
	var noisy_size := Vector2(100.005, 50.005)
	var clean_noisy_size := ScreenPixelSnap.snapped_size(noisy_size, 1.0)
	var zero_scale_size := ScreenPixelSnap.snapped_size(Vector2(10, 10), 0.0)

	assert_eq(rounded_half_scale_size, Vector2(102, 52))
	assert_eq(whole_half_scale_size, whole_size)
	assert_eq(whole_full_scale_size, whole_size)
	assert_eq(clean_noisy_size, Vector2(100, 50))
	assert_eq(zero_scale_size, Vector2(100, 100))


func test_position_offset_snaps_screen_position_through_transform() -> void:
	var fractional_to_screen := Transform2D(0.0, Vector2(10.4, 20.6))

	var fractional_offset := ScreenPixelSnap.position_offset(
		fractional_to_screen, Vector2(10.4, 20.6)
	)

	var whole_to_screen := Transform2D(0.0, Vector2(10.0, 20.0))
	var whole_offset := ScreenPixelSnap.position_offset(whole_to_screen, Vector2(10.0, 20.0))
	var singular_to_screen := Transform2D(0.0, Vector2.ZERO, 0.0, Vector2.ZERO)
	var singular_offset := ScreenPixelSnap.position_offset(singular_to_screen, Vector2(10.4, 20.6))
	var half_scale_to_screen := Transform2D(0.0, Vector2(0.5, 0.5), 0.0, Vector2.ZERO)
	var scaled_offset := ScreenPixelSnap.position_offset(half_scale_to_screen, Vector2(10.4, 20.6))

	assert_almost_eq(fractional_offset.x, -0.4, 0.0001)
	assert_almost_eq(fractional_offset.y, 0.4, 0.0001)
	assert_eq(whole_offset, Vector2.ZERO)
	assert_eq(singular_offset, Vector2.ZERO)
	assert_almost_eq(scaled_offset.x, -0.8, 0.0001)
	assert_almost_eq(scaled_offset.y, 0.8, 0.0001)


func test_position_offset_lands_fractional_local_point_on_whole_pixel() -> void:
	var to_screen := Transform2D(0.0, Vector2(3.0, 5.0), 0.0, Vector2.ZERO)
	var local_point := Vector2(1.7, 2.34)
	var screen_position := to_screen * local_point
	var offset := ScreenPixelSnap.position_offset(to_screen, screen_position)
	var snapped_screen_position := to_screen * (local_point + offset)

	assert_true(snapped_screen_position.is_equal_approx(Vector2(5.0, 12.0)))


func test_snapped_target_snaps_control_and_target_position() -> void:
	var fractional_to_screen := Transform2D(0.0, Vector2(10.4, 20.6))
	var control_position := Vector2(3.0, 4.0)

	var snapped_control := ScreenPixelSnap.snapped_target(
		fractional_to_screen, control_position, control_position
	)

	var offset_target := Vector2(40.0, 4.0)

	var snapped_offset_target := ScreenPixelSnap.snapped_target(
		fractional_to_screen, control_position, offset_target
	)

	var whole_to_screen := Transform2D(0.0, Vector2(10.0, 20.0))

	var snapped_whole_target := ScreenPixelSnap.snapped_target(
		whole_to_screen, Vector2(2.0, 3.0), Vector2(5.0, 3.0)
	)

	assert_almost_eq(snapped_control.x, 2.6, 0.0001)
	assert_almost_eq(snapped_control.y, 4.4, 0.0001)
	assert_almost_eq(snapped_offset_target.x, 39.6, 0.0001)
	assert_almost_eq(snapped_offset_target.y, 4.4, 0.0001)
	assert_eq(snapped_whole_target, Vector2(5.0, 3.0))


func test_snapped_target_snaps_scaled_and_parent_transformed_target() -> void:
	var half_scale_to_screen := Transform2D(0.0, Vector2(0.5, 0.5), 0.0, Vector2.ZERO)
	var scaled_offset_target := Vector2(10.4, 20.6)

	var snapped_scaled_target := ScreenPixelSnap.snapped_target(
		half_scale_to_screen, Vector2.ZERO, scaled_offset_target
	)

	var parent_transform := Transform2D(0.0, Vector2(2.0, 2.0), 0.0, Vector2(5.0, 7.0))
	var control_position := Vector2(10.0, 10.0)
	var parent_to_screen := parent_transform * Transform2D(0.0, control_position)
	var target_position := Vector2(13.3, 10.2)

	var snapped_parent_target := ScreenPixelSnap.snapped_target(
		parent_to_screen, control_position, target_position
	)

	assert_almost_eq(snapped_scaled_target.x, 10.0, 0.0001)
	assert_almost_eq(snapped_scaled_target.y, 20.0, 0.0001)
	assert_almost_eq(snapped_parent_target.x, 13.5, 0.0001)
	assert_almost_eq(snapped_parent_target.y, 10.0, 0.0001)
