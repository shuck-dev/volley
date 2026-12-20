extends GutTest


func test_snapped_size_rounds_up_to_whole_screen_pixels() -> void:
	assert_eq(ScreenPixelSnap.snapped_size(Vector2(101, 51), 0.5), Vector2(102, 52))


func test_snapped_size_leaves_whole_screen_size_unchanged() -> void:
	assert_eq(ScreenPixelSnap.snapped_size(Vector2(380, 190), 0.5), Vector2(380, 190))
	assert_eq(ScreenPixelSnap.snapped_size(Vector2(380, 190), 1.0), Vector2(380, 190))


func test_snapped_size_ignores_float_noise_above_whole_pixel() -> void:
	assert_eq(ScreenPixelSnap.snapped_size(Vector2(100.005, 50.005), 1.0), Vector2(100, 50))


func test_snapped_size_keeps_collapsed_scale_positive() -> void:
	assert_eq(ScreenPixelSnap.snapped_size(Vector2(10, 10), 0.0), Vector2(100, 100))


func test_position_offset_returns_zero_when_transform_singular() -> void:
	var to_screen := Transform2D(0.0, Vector2.ZERO, 0.0, Vector2.ZERO)

	assert_eq(ScreenPixelSnap.position_offset(to_screen, Vector2(10.4, 20.6)), Vector2.ZERO)


func test_position_offset_moves_origin_onto_whole_screen_pixel() -> void:
	var to_screen := Transform2D(0.0, Vector2(10.4, 20.6))
	var offset := ScreenPixelSnap.position_offset(to_screen, to_screen.origin)

	assert_almost_eq(offset.x, -0.4, 0.0001)
	assert_almost_eq(offset.y, 0.4, 0.0001)
	assert_eq((to_screen.origin + offset).round(), Vector2(10, 21))


func test_position_offset_is_zero_when_origin_already_whole() -> void:
	var to_screen := Transform2D(0.0, Vector2(10.0, 20.0))

	assert_eq(ScreenPixelSnap.position_offset(to_screen, to_screen.origin), Vector2.ZERO)


func test_position_offset_converts_screen_remainder_through_scaled_transform() -> void:
	var to_screen := Transform2D(0.0, Vector2(0.5, 0.5), 0.0, Vector2.ZERO)
	var offset := ScreenPixelSnap.position_offset(to_screen, Vector2(10.4, 20.6))

	assert_almost_eq(offset.x, -0.8, 0.0001)
	assert_almost_eq(offset.y, 0.8, 0.0001)


func test_position_offset_lands_fractional_local_point_on_whole_pixel() -> void:
	var to_screen := Transform2D(0.0, Vector2(3.0, 5.0), 0.0, Vector2.ZERO)
	var local_point := Vector2(1.7, 2.34)
	var screen_position := to_screen * local_point
	var offset := ScreenPixelSnap.position_offset(to_screen, screen_position)
	var snapped_screen := to_screen * (local_point + offset)

	assert_true(snapped_screen.is_equal_approx(Vector2(5.0, 12.0)))


func test_snapped_target_moves_control_position_to_whole_pixel() -> void:
	var to_screen := Transform2D(0.0, Vector2(10.4, 20.6))
	var snapped := ScreenPixelSnap.snapped_target(to_screen, Vector2(3.0, 4.0), Vector2(3.0, 4.0))

	assert_almost_eq(snapped.x, 2.6, 0.0001)
	assert_almost_eq(snapped.y, 4.4, 0.0001)


func test_snapped_target_snaps_offset_target_relative_to_control_position() -> void:
	var to_screen := Transform2D(0.0, Vector2(10.4, 20.6))
	var snapped := ScreenPixelSnap.snapped_target(to_screen, Vector2(3.0, 4.0), Vector2(40.0, 4.0))

	assert_almost_eq(snapped.x, 39.6, 0.0001)
	assert_almost_eq(snapped.y, 4.4, 0.0001)


func test_snapped_target_snaps_scaled_transform() -> void:
	var to_screen := Transform2D(0.0, Vector2(0.5, 0.5), 0.0, Vector2.ZERO)
	var snapped := ScreenPixelSnap.snapped_target(to_screen, Vector2.ZERO, Vector2(10.4, 20.6))

	assert_almost_eq(snapped.x, 10.0, 0.0001)
	assert_almost_eq(snapped.y, 20.0, 0.0001)


func test_snapped_target_leaves_whole_pixel_target_unchanged() -> void:
	var to_screen := Transform2D(0.0, Vector2(10.0, 20.0))
	var snapped := ScreenPixelSnap.snapped_target(to_screen, Vector2(2.0, 3.0), Vector2(5.0, 3.0))

	assert_eq(snapped, Vector2(5.0, 3.0))


func test_snapped_target_snaps_under_non_identity_parent_transform() -> void:
	var parent_transform := Transform2D(0.0, Vector2(2.0, 2.0), 0.0, Vector2(5.0, 7.0))
	var control_position := Vector2(10.0, 10.0)
	var to_screen := parent_transform * Transform2D(0.0, control_position)
	var snapped := ScreenPixelSnap.snapped_target(to_screen, control_position, Vector2(13.3, 10.2))

	assert_almost_eq(snapped.x, 13.5, 0.0001)
	assert_almost_eq(snapped.y, 10.0, 0.0001)
