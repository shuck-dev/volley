extends GutTest


func before_each() -> void:
	BallTestHelpers.use_autoloads(self, [BallTestHelpers.make_ball_item("ball_alpha")])


func test_ball_is_on_stack_when_resting_near_drop_point(
	row = use_parameters(_stack_rows())
) -> void:
	var ball: Ball = BallTracker.release_into_rest(
		BallManager.take("ball_alpha"), BallTracker.get_ball_drop_point() + row.offset, Vector2.ZERO
	)

	assert_eq(BallTracker.is_on_stack(ball), row.is_on_stack)


func test_ball_in_play_is_not_on_stack() -> void:
	var ball: Ball = BallTestHelpers.put_ball_in_play(
		"ball_alpha", BallTracker.get_ball_drop_point()
	)

	assert_false(BallTracker.is_on_stack(ball))


func _stack_rows() -> Array:
	return (
		ParameterFactory
		. named_parameters(
			["offset", "is_on_stack"],
			[
				[Vector2(20.0, 0.0), true],  # a little to one side
				[Vector2(0.0, -120.0), true],  # high on the stack
				[Vector2(BallTracker.COURT_BALL_SPAWN_STACK_OFFSET, 0.0), false],  # just past the stack
			]
		)
	)
