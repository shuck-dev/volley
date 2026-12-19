extends GutTest


func test_pool_gap_runs_from_minimum_to_maximum_rest() -> void:
	var pool := SoundscapeOneOffPool.new()
	pool.minimum_gap_seconds = 8.0
	pool.maximum_gap_seconds = 20.0

	assert_eq(pool.gap_seconds(0.0), 8.0)
	assert_almost_eq(pool.gap_seconds(0.5), 14.0, 0.001)
	assert_eq(pool.gap_seconds(1.0), 20.0)


func test_pool_gap_clamps_fraction_outside_range() -> void:
	var pool := SoundscapeOneOffPool.new()
	pool.minimum_gap_seconds = 8.0
	pool.maximum_gap_seconds = 20.0

	assert_eq(pool.gap_seconds(-0.5), 8.0)
	assert_eq(pool.gap_seconds(1.5), 20.0)


func test_pool_point_sits_inside_area_at_fractions() -> void:
	var pool := SoundscapeOneOffPool.new()
	pool.area = Rect2(100.0, 50.0, 200.0, 100.0)

	assert_eq(pool.point_at(Vector2.ZERO), Vector2(100.0, 50.0))
	assert_eq(pool.point_at(Vector2(0.5, 0.5)), Vector2(200.0, 100.0))
	assert_eq(pool.point_at(Vector2.ONE), Vector2(300.0, 150.0))


func test_pool_point_clamps_fractions_outside_range() -> void:
	var pool := SoundscapeOneOffPool.new()
	pool.area = Rect2(100.0, 50.0, 200.0, 100.0)

	assert_eq(pool.point_at(Vector2(-0.5, 1.5)), Vector2(100.0, 150.0))
