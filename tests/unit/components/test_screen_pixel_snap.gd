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
