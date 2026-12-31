extends GutTest

const BallScene: PackedScene = preload("res://scenes/balls/ball.tscn")
const ComebackScene: PackedScene = preload("res://scenes/balls/comeback_ball.tscn")

var _zone: MissZone


func before_each() -> void:
	_zone = autofree(MissZone.new())


func test_ball_rests_with_rally_reset_when_entering_miss_zone() -> void:
	var ball: Ball = _add_ball(BallScene)
	var starting_speed: float = ball.pace.speed
	ball.hit()

	_zone.body_entered.emit(ball)

	assert_eq(ball.play_state, Ball.PlayState.OUT_REST)
	assert_eq(ball.pace.speed, starting_speed)
	assert_eq(ball.rally.accumulated_soul, 0.0)


func test_held_ball_does_not_miss_when_entering_miss_zone() -> void:
	var ball: Ball = _add_ball(BallScene)
	ball.enter_out_held()
	watch_signals(ball)

	_zone.body_entered.emit(ball)

	assert_signal_not_emitted(ball, "missed")


func test_thrown_ball_does_not_miss_when_entering_miss_zone_in_flight() -> void:
	var ball: Ball = _add_ball(BallScene)
	ball.throw.start()
	watch_signals(ball)

	_zone.body_entered.emit(ball)

	assert_signal_not_emitted(ball, "missed")


func test_comeback_ball_can_rescue_again_after_miss() -> void:
	var ball: ComebackBall = _add_ball(ComebackScene)
	ball.rescue()

	# One second at 360 degrees per second finishes the half turn.
	ball.rescuing(1.0)

	_zone.body_entered.emit(ball)

	var rescued: bool = ball.rescue()

	assert_true(rescued)


func test_comeback_ball_does_not_miss_when_entering_miss_zone_during_rescue() -> void:
	var ball: ComebackBall = _add_ball(ComebackScene)
	ball.rescue()
	watch_signals(ball)

	_zone.body_entered.emit(ball)

	assert_signal_not_emitted(ball, "missed")


func test_thrown_comeback_ball_keeps_rescue_when_entering_miss_zone() -> void:
	var ball: ComebackBall = _add_ball(ComebackScene)
	ball.throw.start()

	_zone.body_entered.emit(ball)

	var rescued: bool = ball.rescue()

	assert_true(rescued)


func _add_ball(scene: PackedScene) -> Ball:
	var ball: Ball = add_child_autofree(scene.instantiate())
	ball.register_miss_zone(_zone)

	return ball
