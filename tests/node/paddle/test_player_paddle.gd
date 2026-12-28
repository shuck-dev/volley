extends GutTest

const PLAYER_PADDLE_SCENE: PackedScene = preload("res://scenes/entities/player_paddle.tscn")
const HOLD_FRAMES: int = 5


func test_player_takes_over_once_when_steering_while_input_is_blocked(
	action: StringName = use_parameters([&"paddle_up", &"paddle_down"])
) -> void:
	BallTestHelpers.use_autoloads(self, [BallTestHelpers.make_ball_item("ball_alpha")])

	var sam: PlayerPaddle = PLAYER_PADDLE_SCENE.instantiate()
	sam.input_blocked = true

	add_child_autofree(sam)
	watch_signals(sam)

	Input.action_press(action)

	await InputTestHelpers.wait_physics_frames(self, HOLD_FRAMES)

	Input.action_release(action)

	assert_signal_emit_count(sam, "takeover_requested", 1)
