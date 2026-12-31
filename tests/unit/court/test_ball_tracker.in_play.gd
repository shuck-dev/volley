extends GutTest


func before_each() -> void:
	BallTestHelpers.use_autoloads(self, [BallTestHelpers.make_ball_item("ball_alpha")])


func test_in_play_count_is_zero_when_no_ball_is_in_play() -> void:
	assert_eq(BallTracker.count_balls_in_play(), 0)


func test_in_play_count_includes_balls_in_normal_and_arc_play() -> void:
	var normal_ball: Ball = BallTestHelpers.put_ball_in_play("ball_alpha", Vector2.ZERO)
	var arc_ball: Ball = BallTestHelpers.put_ball_in_play("ball_alpha", Vector2.ZERO)

	arc_ball.set_play_state(Ball.PlayState.PLAY_ARC)

	assert_eq(normal_ball.play_state, Ball.PlayState.PLAY_NORMAL)
	assert_eq(BallTracker.count_balls_in_play(), 2)


func test_in_play_count_excludes_resting_ball() -> void:
	var ball_key: String = BallManager.take("ball_alpha")

	BallTracker.release_into_rest(ball_key, Vector2.ZERO, Vector2.ZERO)

	assert_eq(BallTracker.count_balls_in_play(), 0)


func test_tracker_announces_once_when_last_of_two_balls_leaves_play() -> void:
	var resting_ball: Ball = BallTestHelpers.put_ball_in_play("ball_alpha", Vector2.ZERO)
	var removed_ball: Ball = BallTestHelpers.put_ball_in_play("ball_alpha", Vector2.ZERO)
	watch_signals(BallTracker)

	BallTracker.release_into_rest(resting_ball.ball_key, Vector2.ZERO, Vector2.ZERO)

	assert_signal_not_emitted(BallTracker, "last_ball_left_play")

	BallTracker.release_ball(removed_ball.ball_key)
	BallTracker.release_ball(resting_ball.ball_key)

	assert_signal_emit_count(BallTracker, "last_ball_left_play", 1)
