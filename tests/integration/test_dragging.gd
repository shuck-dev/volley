extends GutTest

const COURT_OFFSET: Vector2 = Vector2(50, -25)
const BESIDE_COURT_OFFSET: Vector2 = Vector2(1200, 0)
const SECOND_BALL_OFFSET: Vector2 = Vector2(150, 0)
const LANDING_TOLERANCE: Vector2 = Vector2(5, 5)

# How far from the cursor a ball in a full hand may land, in pixels.
const HAND_REACH: float = 30.0

var _venue: Venue
var _court: Court


func before_each() -> void:
	VenueTestHelpers.prepare_world(self, [BallTestHelpers.make_ball_item("ball_alpha")])
	VenueTestHelpers.own_upgrades([UpgradeManager.PLUCK_KEY] as Array[StringName])

	_venue = await VenueTestHelpers.open_venue(self)
	_court = VenueTestHelpers.find_in_venue(_venue, "Court")


func after_each() -> void:
	await get_tree().process_frame


func test_drag_ball_and_drop_it_on_court() -> void:
	var live_ball: Ball = _put_ball_in_play_at_court_centre()
	var ball_key: String = live_ball.ball_key

	await InputTestHelpers.drag_ball(self, live_ball, _screen_position_beside_court(COURT_OFFSET))

	var landed: Ball = BallTracker.get_ball_for_key(ball_key)

	assert_not_null(landed)
	assert_almost_eq(landed.global_position, _court_position(COURT_OFFSET), LANDING_TOLERANCE)


func test_drag_ball_and_drop_it_in_venue() -> void:
	var live_ball: Ball = _put_ball_in_play_at_court_centre()
	var ball_key: String = live_ball.ball_key

	await InputTestHelpers.drag_ball(
		self, live_ball, _screen_position_beside_court(BESIDE_COURT_OFFSET)
	)

	var resting: Ball = BallTracker.get_ball_for_key(ball_key)

	assert_not_null(resting, "the ball rests in the venue")
	assert_almost_eq(
		resting.global_position.x, _court_position(BESIDE_COURT_OFFSET).x, LANDING_TOLERANCE.x
	)
	assert_eq(resting.linear_velocity.x, 0.0, "the ball stays where it is set down")
	assert_false(resting.is_in_play())


func test_drag_ball_to_court_twice() -> void:
	var live_ball: Ball = _put_ball_in_play_at_court_centre()
	var ball_key: String = live_ball.ball_key
	var court_screen_point: Vector2 = _screen_position_beside_court(COURT_OFFSET)

	await InputTestHelpers.drag_ball(self, live_ball, court_screen_point)

	await InputTestHelpers.drag_ball(
		self, BallTracker.get_ball_for_key(ball_key), court_screen_point
	)

	var balls_for_key: Array[Ball] = BallTracker.get_balls().filter(
		func(ball: Ball) -> bool: return ball.ball_key == ball_key
	)

	assert_eq(balls_for_key.size(), 1)


func test_sweep_up_second_ball_and_drop_both_in_venue() -> void:
	VenueTestHelpers.own_upgrades([UpgradeManager.PLUCK_CAPACITY_KEY] as Array[StringName])

	var first_key: String = _put_ball_in_play_at_court_centre().ball_key

	var second_ball: Ball = BallTestHelpers.put_ball_in_play(
		"ball_alpha", _court_position(SECOND_BALL_OFFSET), Vector2.ZERO
	)

	var second_key: String = second_ball.ball_key

	await InputTestHelpers.press_at(self, _screen_position_beside_court(Vector2.ZERO))

	# One frame carries the cursor past the ball, as a quick hand does.
	InputTestHelpers.move_to(_screen_position_beside_court(SECOND_BALL_OFFSET * 2.0))

	await get_tree().process_frame

	await InputTestHelpers.release_at(self, _screen_position_beside_court(BESIDE_COURT_OFFSET))

	var first: Ball = BallTracker.get_ball_for_key(first_key)
	var second: Ball = BallTracker.get_ball_for_key(second_key)

	assert_not_null(first, "the first ball leaves the hand")
	assert_not_null(second, "the second ball leaves the hand")
	assert_eq(first.play_state, Ball.PlayState.OUT_REST)
	assert_eq(second.play_state, Ball.PlayState.OUT_REST)
	assert_almost_eq(first.global_position.x, _court_position(BESIDE_COURT_OFFSET).x, HAND_REACH)
	assert_almost_eq(second.global_position.x, _court_position(BESIDE_COURT_OFFSET).x, HAND_REACH)
	assert_gt(
		absf(second.global_position.x - first.global_position.x),
		HeldBall.COLLISION_RADIUS * 2.0,
		"the balls land apart"
	)


func _put_ball_in_play_at_court_centre() -> Ball:
	return BallTestHelpers.put_ball_in_play("ball_alpha", _court.global_position, Vector2.ZERO)


func _court_position(offset: Vector2) -> Vector2:
	return _court.global_position + offset


func _screen_position_beside_court(offset: Vector2) -> Vector2:
	return InputTestHelpers.screen_position_of(self, _court_position(offset))


class TestKit:
	extends GutTest

	const BALL_SCREEN_POSITION: Vector2 = Vector2(400, 300)
	const COURT_OFFSET: Vector2 = Vector2(50, -25)

	var _venue: Venue
	var _court: Court
	var _kit: BallKit

	func before_each() -> void:
		var items: Array[BallDefinition] = [
			BallTestHelpers.make_ball_item("ball_alpha"),
			BallTestHelpers.make_ball_item("ball_beta"),
		]

		# One slot, as a new player's kit size upgrade grants.
		VenueTestHelpers.prepare_world(self, items)

		VenueTestHelpers.own_upgrades(
			[BallKit.KIT_SIZE_UPGRADE, UpgradeManager.PLUCK_KEY] as Array[StringName]
		)

		_venue = await VenueTestHelpers.open_venue(self)
		_court = VenueTestHelpers.find_in_venue(_venue, "Court")
		_kit = VenueTestHelpers.find_in_venue(_venue, "BallKit")

	func after_each() -> void:
		await get_tree().process_frame

	func test_drag_ball_and_drop_it_on_kit_slot() -> void:
		var live_ball: Ball = _put_ball_in_play_on_screen("ball_alpha")
		var ball_key: String = live_ball.ball_key

		await InputTestHelpers.drag_ball(self, live_ball, _slot_screen_position())

		assert_true(BallManager.get_balls_in(Placement.Location.IN_KIT).has(ball_key))
		assert_null(BallTracker.get_ball_for_key(ball_key), "the ball leaves the court")

	func test_drag_different_ball_onto_full_kit_slot_and_drop_it_on_court() -> void:
		var kitted_key: String = await _drag_ball_into_slot("ball_alpha")
		var live_ball: Ball = _put_ball_in_play_on_screen("ball_beta")
		var ball_key: String = live_ball.ball_key

		var drag_controller: ItemDragController = VenueTestHelpers.find_in_venue(
			_venue, "ItemDragController"
		)

		await InputTestHelpers.drag_ball(self, live_ball, _slot_screen_position())

		assert_true(
			drag_controller.is_holding(), "the full slot refuses the ball, which stays in hand"
		)
		assert_true(BallManager.get_balls_in(Placement.Location.IN_KIT).has(kitted_key))

		await InputTestHelpers.release_at(self, _court_screen_position())

		assert_not_null(BallTracker.get_ball_for_key(ball_key), "the ball lands on the court")
		assert_true(BallManager.is_on_court(ball_key))

	func test_take_ball_from_kit_and_drop_it_on_court() -> void:
		var ball_key: String = await _drag_ball_into_slot("ball_alpha")

		await InputTestHelpers.drag(self, _slot_screen_position(), _court_screen_position())

		assert_not_null(BallTracker.get_ball_for_key(ball_key), "the ball is on the court")
		assert_true(BallManager.is_on_court(ball_key))

	func _drag_ball_into_slot(item_key: String) -> String:
		var live_ball: Ball = _put_ball_in_play_on_screen(item_key)
		var ball_key: String = live_ball.ball_key

		await InputTestHelpers.drag_ball(self, live_ball, _slot_screen_position())

		return ball_key

	func _court_screen_position() -> Vector2:
		return InputTestHelpers.screen_position_of(self, _court.global_position + COURT_OFFSET)

	func _slot_screen_position() -> Vector2:
		var slot: KitSlot = _kit.slot_container.get_child(0)

		return slot.get_global_rect().get_center()

	func _put_ball_in_play_on_screen(item_key: String) -> Ball:
		var world_position: Vector2 = (
			get_viewport().canvas_transform.affine_inverse() * BALL_SCREEN_POSITION
		)

		return BallTestHelpers.put_ball_in_play(item_key, world_position, Vector2.ZERO)


class TestGoop:
	extends GutTest

	const GoopBallScene: PackedScene = preload("res://scenes/balls/goop_ball.tscn")
	const GOOP_OFFSET: Vector2 = Vector2(-300, 0)
	const SPLIT_OFFSET: Vector2 = Vector2(200, 0)
	const BESIDE_COURT_OFFSET: Vector2 = Vector2(1200, 0)

	var _venue: Venue
	var _court: Court
	var _split: Ball

	func before_each() -> void:
		VenueTestHelpers.prepare_world(self, [BallTestHelpers.make_ball_item("ball_alpha")])
		VenueTestHelpers.own_upgrades([UpgradeManager.PLUCK_KEY] as Array[StringName])

		_venue = await VenueTestHelpers.open_venue(self)
		_court = VenueTestHelpers.find_in_venue(_venue, "Court")

		var court_centre: Vector2 = _court.global_position
		var goop: GoopBall = GoopBallScene.instantiate()

		BallTracker.add_child(goop)

		goop.global_position = court_centre + GOOP_OFFSET

		_split = BallTracker.spawn_temporary(
			GoopBallScene, court_centre + SPLIT_OFFSET, Vector2.ZERO
		)

	func after_each() -> void:
		await get_tree().process_frame

	func test_drag_goop_split_off_court() -> void:
		var beside_court: Vector2 = _court.global_position + BESIDE_COURT_OFFSET

		await InputTestHelpers.drag_ball(
			self, _split, InputTestHelpers.screen_position_of(self, beside_court)
		)

		assert_false(is_instance_valid(_split))
