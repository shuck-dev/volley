extends GutTest

var _paddle: Paddle
var _controller: SoloController


func before_each() -> void:
	BallTestHelpers.use_autoloads(self, [BallTestHelpers.make_ball_item("ball_alpha")])
	VenueTestHelpers.own_upgrades([UpgradeManager.HELPING_HAND_KEY])

	_paddle = autofree(Paddle.new())
	_controller = SoloController.new()
	_controller.config = PaddleAIConfig.new()
	_controller.paddle = _paddle
	_controller.set_physics_process(false)

	add_child_autofree(_controller)


func test_sam_plays_alone_when_no_ball_is_in_play() -> void:
	watch_signals(_controller)

	_controller.toggle()

	assert_signal_emitted_with_parameters(_controller, "solo_toggled", [true])
	assert_true(_paddle.input_blocked)


func test_sam_hands_control_to_player_when_he_stops_playing_alone() -> void:
	_controller.toggle()

	assert_true(_paddle.input_blocked, "precondition: Sam plays alone")

	_controller.toggle()

	assert_false(_paddle.input_blocked)
