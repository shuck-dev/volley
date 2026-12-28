extends GutTest

const PLAYER_PADDLE_SCENE: PackedScene = preload("res://scenes/entities/player_paddle.tscn")
const HOLD_FRAMES: int = 5


func test_sam_asks_for_takeover_once_when_up_is_held_while_input_is_blocked() -> void:
	BallTestHelpers.use_autoloads(self, [BallTestHelpers.make_ball_item("ball_alpha")])

	var sam: PlayerPaddle = PLAYER_PADDLE_SCENE.instantiate()
	sam.input_blocked = true

	add_child_autofree(sam)
	watch_signals(sam)

	await InputTestHelpers.hold_key(self, KEY_W, HOLD_FRAMES)

	assert_signal_emit_count(sam, "takeover_requested", 1)
