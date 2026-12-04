extends GutTest

const ItemDragControllerScript: GDScript = preload("res://scripts/items/item_drag_controller.gd")


func before_each() -> void:
	BallTestHelpers.use_autoloads(self, [BallTestHelpers.make_ball_item("ball_alpha")])
	InputTestHelpers.use_real_input(self)

	add_child_autofree(ItemDragControllerScript.new())

	BallTestHelpers.make_drop_targets(self)

	await get_tree().process_frame


func after_each() -> void:
	await get_tree().process_frame


func test_grab_live_ball_and_release_over_court_spawns_it_there() -> void:
	var key: String = BallManager.take("ball_alpha")
	BallManager.activate(key)

	var live_ball: Ball = BallTracker.bring_into_play(key, Vector2.ZERO, Vector2(200, 0))
	var court_point := Vector2(50, -25)

	assert_not_null(live_ball)

	await InputTestHelpers.drag_ball(
		self, live_ball, InputTestHelpers.screen_position_of(self, court_point)
	)

	var reinstated: Ball = BallTracker.get_ball_for_key(key)

	assert_not_null(reinstated)
	assert_eq(reinstated.global_position, court_point)
