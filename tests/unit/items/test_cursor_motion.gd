extends GutTest


func test_velocity_ignores_movement_older_than_window() -> void:
	var motion := CursorMotion.new()

	motion.track(Vector2.ZERO, 0.0)
	motion.track(Vector2(500, 0), 1.0)
	motion.track(Vector2(510, 0), 1.05)

	assert_almost_eq(motion.velocity(), Vector2(200, 0), Vector2(0.1, 0.1))
