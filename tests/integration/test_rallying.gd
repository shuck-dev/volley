extends GutTest

const CourtScene: PackedScene = preload("res://scenes/court.tscn")
const SERVE_POSITION: Vector2 = Vector2(-200, 0)
const SERVE_VELOCITY: Vector2 = Vector2(-600, 0)
const MOVE_FRAMES: int = 10
const RALLY_TIMEOUT_SECONDS: float = 5.0

var _court: Court
var _paddle: PlayerPaddle


func before_each() -> void:
	BallTestHelpers.use_autoloads(self, [BallTestHelpers.make_ball_item("ball_alpha")])
	InputTestHelpers.use_real_input(self)

	_court = CourtScene.instantiate()
	add_child_autofree(_court)
	_paddle = _court.player_paddle

	await get_tree().physics_frame


func after_each() -> void:
	await get_tree().process_frame


func test_the_paddle_moves_up_when_the_up_key_is_held() -> void:
	var start_y: float = _paddle.global_position.y

	await InputTestHelpers.hold_key(self, KEY_UP, MOVE_FRAMES)

	assert_lt(_paddle.global_position.y, start_y)


func test_the_paddle_moves_down_when_the_down_key_is_held() -> void:
	await InputTestHelpers.hold_key(self, KEY_UP, MOVE_FRAMES)

	var start_y: float = _paddle.global_position.y

	await InputTestHelpers.hold_key(self, KEY_DOWN, MOVE_FRAMES)

	assert_gt(_paddle.global_position.y, start_y)


func test_a_ball_comes_back_and_counts_a_volley_when_the_paddle_meets_it() -> void:
	watch_signals(_court)

	var ball: Ball = _serve_at_paddle()

	var returned: bool = await wait_until(
		func() -> bool: return is_instance_valid(ball) and ball.linear_velocity.x > 0.0,
		RALLY_TIMEOUT_SECONDS
	)

	assert_true(returned, "the paddle sends the ball back across the court")
	assert_signal_emitted_with_parameters(_court, "volley_count_changed", [1])


func test_a_ball_is_missed_when_the_paddle_dodges_it() -> void:
	watch_signals(_paddle)
	watch_signals(BallTracker)
	_serve_at_paddle()

	InputTestHelpers.press_key(KEY_UP)

	var missed: bool = await wait_until(
		func() -> bool: return get_signal_emit_count(BallTracker, "ball_missed") > 0,
		RALLY_TIMEOUT_SECONDS
	)

	InputTestHelpers.release_key(KEY_UP)

	assert_true(missed, "the ball gets past the paddle")
	assert_signal_not_emitted(_paddle, "paddle_hit")


func _serve_at_paddle() -> Ball:
	var serve_position := Vector2(SERVE_POSITION.x, _paddle.global_position.y)

	return BallTestHelpers.put_ball_in_play("ball_alpha", serve_position, SERVE_VELOCITY)
