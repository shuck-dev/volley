extends GutTest

const COURT_POINT: Vector2 = Vector2(50, -25)
const VENUE_SCREEN_POSITION: Vector2 = Vector2(-1500, 0)


func before_each() -> void:
	BallTestHelpers.use_drag_world(self, [BallTestHelpers.make_ball_item("ball_alpha")])

	await get_tree().process_frame


func after_each() -> void:
	await get_tree().process_frame


func test_a_ball_lands_where_it_was_dropped_when_dropped_on_the_court() -> void:
	var live_ball: Ball = BallTestHelpers.put_ball_in_play("ball_alpha", Vector2.ZERO)
	var ball_key: String = live_ball.ball_key

	await InputTestHelpers.drag_ball(
		self, live_ball, InputTestHelpers.screen_position_of(self, COURT_POINT)
	)

	var landed: Ball = BallTracker.get_ball_for_key(ball_key)

	assert_not_null(landed)
	assert_eq(landed.global_position, COURT_POINT)


func test_a_ball_stays_loose_in_the_venue_when_dropped_there() -> void:
	var live_ball: Ball = BallTestHelpers.put_ball_in_play("ball_alpha", Vector2.ZERO)
	var ball_key: String = live_ball.ball_key

	await InputTestHelpers.drag_ball(self, live_ball, VENUE_SCREEN_POSITION)

	assert_true(BallManager.is_loose_in_venue(ball_key))


func test_a_ball_stays_one_ball_when_grabbed_twice() -> void:
	var live_ball: Ball = BallTestHelpers.put_ball_in_play("ball_alpha", Vector2.ZERO)
	var ball_key: String = live_ball.ball_key
	var court_screen_point: Vector2 = InputTestHelpers.screen_position_of(self, COURT_POINT)

	await InputTestHelpers.drag_ball(self, live_ball, court_screen_point)

	await InputTestHelpers.drag_ball(
		self, BallTracker.get_ball_for_key(ball_key), court_screen_point
	)

	var balls_for_key: Array[Ball] = BallTracker.get_balls().filter(
		func(ball: Ball) -> bool: return ball.ball_key == ball_key
	)

	assert_eq(balls_for_key.size(), 1)


class TestKit:
	extends GutTest

	const BALL_SCREEN_POSITION: Vector2 = Vector2(400, 300)
	const KIT_POSITION: Vector2 = Vector2(1500, 300)
	const CAMERA_PAN: Vector2 = Vector2(10000, 0)
	const NOWHERE_SCREEN_POSITION: Vector2 = Vector2(-99999, -99999)

	var _drag: ItemDragController
	var _kit: BallKit

	func before_each() -> void:
		_drag = BallTestHelpers.use_drag_world(self, [BallTestHelpers.make_ball_item("ball_alpha")])
		_kit = BallTestHelpers.make_kit(self, _drag, 1)
		_kit.position = KIT_POSITION

	func after_each() -> void:
		await get_tree().process_frame

	func test_a_ball_goes_into_the_kit_when_dropped_on_a_slot() -> void:
		get_viewport().canvas_transform = Transform2D(0.0, -CAMERA_PAN)

		var live_ball: Ball = _put_ball_in_play_on_screen()
		var ball_key: String = live_ball.ball_key

		assert_false(
			_venue_covers(_slot_world_position()),
			"precondition: no world drop target sits under the Kit slot",
		)

		await InputTestHelpers.drag_ball(self, live_ball, _slot_screen_position())

		assert_eq(BallManager.get_placement(ball_key), Placement.Location.IN_KIT)

	func test_the_kit_takes_a_ball_dropped_where_it_overlaps_the_venue() -> void:
		var live_ball: Ball = _put_ball_in_play_on_screen()
		var ball_key: String = live_ball.ball_key

		assert_true(
			_venue_covers(_slot_world_position()),
			"precondition: the venue drop target also sits under the Kit slot",
		)

		await InputTestHelpers.drag_ball(self, live_ball, _slot_screen_position())

		assert_eq(BallManager.get_placement(ball_key), Placement.Location.IN_KIT)

	func test_a_full_slot_refuses_a_different_ball_which_lands_in_the_venue() -> void:
		var alpha: BallDefinition = BallTestHelpers.make_ball_item("ball_alpha")
		var beta: BallDefinition = BallTestHelpers.make_ball_item("ball_beta")

		BallManager.items.assign([alpha, beta] as Array[BallDefinition])

		var kitted_key: String = BallManager.take("ball_alpha")
		BallManager.add_to_kit(kitted_key, 0)

		var live_ball: Ball = _put_ball_in_play_on_screen("ball_beta")
		var ball_key: String = live_ball.ball_key

		assert_eq(
			BallManager.get_balls_in(Placement.Location.IN_KIT).size(),
			1,
			"precondition: the single Kit slot is full"
		)

		await InputTestHelpers.drag_ball(self, live_ball, _slot_screen_position())

		assert_true(BallManager.is_loose_in_venue(ball_key))
		assert_eq(BallManager.get_placement(kitted_key), Placement.Location.IN_KIT)

	func test_a_ball_comes_into_play_when_taken_from_the_kit_and_dropped_on_the_court() -> void:
		var ball_key: String = BallManager.take("ball_alpha")
		BallManager.add_to_kit(ball_key, 0)

		await InputTestHelpers.drag(
			self, _slot_screen_position(), InputTestHelpers.screen_position_of(self, COURT_POINT)
		)

		assert_true(BallManager.is_on_court(ball_key))
		assert_not_null(BallTracker.get_ball_for_key(ball_key))

	func test_a_ball_stays_in_the_kit_when_taken_from_it_and_dropped_nowhere() -> void:
		var ball_key: String = BallManager.take("ball_alpha")
		BallManager.add_to_kit(ball_key, 0)
		watch_signals(_drag)

		await InputTestHelpers.press_at(self, _slot_screen_position())

		assert_signal_emitted(
			_drag, "pickup_started", "precondition: the press grabs the kitted ball"
		)

		await InputTestHelpers.release_at(self, NOWHERE_SCREEN_POSITION)

		assert_signal_not_emitted(_drag, "drop_completed")
		assert_eq(BallManager.get_placement(ball_key), Placement.Location.IN_KIT)
		assert_null(BallTracker.get_ball_for_key(ball_key))

	func _slot_screen_position() -> Vector2:
		var slot: KitSlot = _kit.slot_container.get_child(0)

		return slot.get_global_rect().get_center()

	func _slot_world_position() -> Vector2:
		return get_viewport().canvas_transform.affine_inverse() * _slot_screen_position()

	func _venue_covers(world_position: Vector2) -> bool:
		var venue_size: Vector2 = BallTestHelpers.VENUE_SIZE

		return Rect2(-venue_size / 2, venue_size).has_point(world_position)

	func _put_ball_in_play_on_screen(item_key: String = "ball_alpha") -> Ball:
		var world_position: Vector2 = (
			get_viewport().canvas_transform.affine_inverse() * BALL_SCREEN_POSITION
		)

		return BallTestHelpers.put_ball_in_play(item_key, world_position)


class TestGoop:
	extends GutTest

	const GoopBallScene: PackedScene = preload("res://scenes/balls/goop_ball.tscn")
	const GOOP_POSITION: Vector2 = Vector2(250, 300)
	const SPLIT_POSITION: Vector2 = Vector2(550, 300)
	const CLOSING_SPEED: Vector2 = Vector2(300, 0)
	const OFF_COURT_SCREEN_POSITION: Vector2 = Vector2(-1000, 0)
	const MERGE_TIMEOUT_SECONDS: float = 3.0

	var _goop: GoopBall
	var _split: Ball

	func before_each() -> void:
		BallTestHelpers.use_drag_world(self, [BallTestHelpers.make_ball_item("ball_alpha")])

		_goop = GoopBallScene.instantiate()

		BallTracker.add_child(_goop)

		_goop.global_position = GOOP_POSITION
		_split = BallTracker.spawn_temporary(GoopBallScene, SPLIT_POSITION, Vector2.ZERO)

	func after_each() -> void:
		await get_tree().process_frame

	func test_a_goop_split_disappears_when_dragged_off_the_court() -> void:
		await InputTestHelpers.drag_ball(self, _split, OFF_COURT_SCREEN_POSITION)

		assert_false(is_instance_valid(_split))

	func test_a_goop_split_merges_back_when_it_meets_its_goop() -> void:
		_goop.linear_velocity = CLOSING_SPEED
		_split.linear_velocity = -CLOSING_SPEED

		var merged: bool = await wait_until(
			func() -> bool: return not is_instance_valid(_split), MERGE_TIMEOUT_SECONDS
		)

		assert_true(merged, "the split merges into the goop it touches")
		assert_true(is_instance_valid(_goop))
