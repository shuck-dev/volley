extends GutTest


func before_each() -> void:
	BallTestHelpers.use_autoloads(self, [BallTestHelpers.make_ball_item("ball_alpha")])


func test_ball_resting_beside_drop_point_is_on_stack() -> void:
	var ball: Ball = _rest_ball_from_drop_point(Vector2(20.0, 0.0))

	assert_true(BallTracker.is_on_stack(ball))


func test_ball_resting_high_above_drop_point_is_on_stack() -> void:
	var ball: Ball = _rest_ball_from_drop_point(Vector2(0.0, -120.0))

	assert_true(BallTracker.is_on_stack(ball))


func test_ball_resting_at_edge_of_stack_is_not_on_stack() -> void:
	var stack_edge := Vector2(BallTracker.COURT_BALL_SPAWN_STACK_OFFSET, 0.0)
	var ball: Ball = _rest_ball_from_drop_point(stack_edge)

	assert_false(BallTracker.is_on_stack(ball))


func test_ball_in_play_is_not_on_stack() -> void:
	var ball: Ball = BallTestHelpers.put_ball_in_play(
		"ball_alpha", BallTracker.get_ball_drop_point()
	)

	assert_false(BallTracker.is_on_stack(ball))


func _rest_ball_from_drop_point(offset: Vector2) -> Ball:
	return BallTracker.release_into_rest(
		BallManager.take("ball_alpha"), BallTracker.get_ball_drop_point() + offset, Vector2.ZERO
	)
