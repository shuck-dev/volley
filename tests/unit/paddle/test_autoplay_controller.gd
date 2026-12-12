extends GutTest

var _paddle: Paddle
var _controller: AutoplayController


func before_each() -> void:
	BallTestHelpers.use_autoloads(self, [BallTestHelpers.make_ball_item("ball_alpha")])

	_paddle = autofree(Paddle.new())
	_controller = AutoplayController.new()
	_controller.config = PaddleAIConfig.new()
	_controller.paddle = _paddle
	_controller.set_physics_process(false)

	add_child_autofree(_controller)


func test_autoplay_turns_on_with_no_ball_in_play() -> void:
	watch_signals(_controller)

	_controller.toggle()

	assert_signal_emitted_with_parameters(_controller, "autoplay_toggled", [true])
	assert_true(_paddle.input_blocked)


func test_a_ball_put_into_play_while_autoplay_is_on_becomes_the_controller_ball() -> void:
	_controller.toggle()

	var served: Ball = BallTestHelpers.put_ball_in_play("ball_alpha", Vector2.ZERO)

	assert_true(_paddle.input_blocked, "autoplay stays on as the ball arrives")
	assert_eq(_controller.ball, served)


func test_turning_autoplay_off_hands_control_back() -> void:
	_controller.toggle()

	assert_true(_paddle.input_blocked, "precondition: autoplay is on")

	_controller.toggle()

	assert_false(_paddle.input_blocked)
