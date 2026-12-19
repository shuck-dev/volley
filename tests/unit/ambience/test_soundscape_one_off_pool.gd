extends GutTest


func test_one_off_sound_rest_ranges_from_minimum_to_maximum() -> void:
	var pool := SoundscapeOneOffPool.new()

	assert_eq(pool.gap_seconds(0.0), pool.minimum_gap_seconds)
	assert_eq(pool.gap_seconds(1.0), pool.maximum_gap_seconds)


func test_one_off_sound_position_ranges_across_area() -> void:
	var pool := SoundscapeOneOffPool.new()
	pool.area = Rect2(100.0, 50.0, 200.0, 100.0)

	assert_eq(pool.point_at(Vector2.ZERO), pool.area.position)
	assert_eq(pool.point_at(Vector2.ONE), pool.area.end)
