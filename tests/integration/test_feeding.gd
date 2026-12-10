extends GutTest

const FeederScene: PackedScene = preload("res://scenes/entities/feeder.tscn")
const FEEDER_POSITION: Vector2 = Vector2(300, 0)
const HOPPER_OFFSET: Vector2 = Vector2(0, -55)


func before_each() -> void:
	BallTestHelpers.use_drag_world(self, [BallTestHelpers.make_ball_item("ball_alpha")])

	var feeder: Feeder = FeederScene.instantiate()

	feeder.position = FEEDER_POSITION

	add_child_autofree(feeder)

	feeder.serve_timer.stop()

	await get_tree().process_frame


func after_each() -> void:
	await get_tree().process_frame


func test_a_ball_dropped_on_the_feeder_is_loaded_into_it() -> void:
	var live_ball: Ball = BallTestHelpers.put_ball_in_play("ball_alpha", Vector2.ZERO)
	var ball_key: String = live_ball.ball_key

	await InputTestHelpers.drag_ball(
		self, live_ball, InputTestHelpers.screen_position_of(self, FEEDER_POSITION + HOPPER_OFFSET)
	)

	assert_eq(BallManager.get_placement(ball_key), Placement.Location.IN_FEEDER)
	assert_null(BallTracker.get_ball_for_key(ball_key))
