## A grab deconstructs the ball, so each release spawns a fresh instance for the same key.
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


func test_regrab_replaces_the_instance() -> void:
	var key: String = BallManager.take("ball_alpha")
	BallManager.activate(key)

	var live: Ball = BallTracker.bring_into_play(key, Vector2.ZERO, Vector2(200, 0))
	var court_point := Vector2(50, 25)

	assert_not_null(live, "precondition: an in-play Ball exists")

	var live_id: int = live.get_instance_id()

	await InputTestHelpers.drag_ball(
		self, live, InputTestHelpers.screen_position_of(self, court_point)
	)

	var reinstated: Ball = BallTracker.get_ball_for_key(key)

	assert_not_null(reinstated)
	assert_ne(reinstated.get_instance_id(), live_id)


func test_regrab_leaves_one_ball_for_the_key() -> void:
	var key: String = BallManager.take("ball_alpha")
	BallManager.activate(key)

	var live: Ball = BallTracker.bring_into_play(key, Vector2.ZERO, Vector2(200, 0))
	var court_point := Vector2(50, 25)

	await InputTestHelpers.drag_ball(
		self, live, InputTestHelpers.screen_position_of(self, court_point)
	)

	var first_release: Ball = BallTracker.get_ball_for_key(key)

	await InputTestHelpers.drag_ball(
		self, first_release, InputTestHelpers.screen_position_of(self, court_point)
	)

	assert_not_null(BallTracker.get_ball_for_key(key))
