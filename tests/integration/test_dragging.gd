extends GutTest

const COURT_OFFSET: Vector2 = Vector2(50, -25)
const BESIDE_COURT_OFFSET: Vector2 = Vector2(1200, 0)
const LANDING_TOLERANCE: Vector2 = Vector2(5, 5)
const THROW_TIMEOUT_SECONDS: float = 2.0

const THROW_PATH: Array[Vector2] = [Vector2(-1100, -200), Vector2(-1020, -210), Vector2(-940, -220)]

var _venue: Venue
var _court: Court


func before_each() -> void:
	VenueTestHelpers.prepare_world(self, [BallTestHelpers.make_ball_item("ball_alpha")])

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


func test_throw_ball_onto_court_from_outside_it() -> void:
	var live_ball: Ball = _put_ball_in_play_at_court_centre()
	var ball_key: String = live_ball.ball_key

	await InputTestHelpers.press_at(self, _screen_position_beside_court(Vector2.ZERO))

	InputTestHelpers.move_to(_screen_position_beside_court(THROW_PATH[0]))

	# The throw's speed comes from the hand's last moments, so the carry here must fall outside them.
	await wait_seconds(ItemDragController.CURSOR_SAMPLE_WINDOW * 2.0)

	for offset: Vector2 in THROW_PATH:
		InputTestHelpers.move_to(_screen_position_beside_court(offset))

		await get_tree().process_frame

	await InputTestHelpers.release_at(self, _screen_position_beside_court(THROW_PATH[-1]))

	var thrown: Ball = BallTracker.get_ball_for_key(ball_key)

	assert_false(thrown.is_in_play(), "the ball leaves the hand outside the court")

	var joined: bool = await wait_until(thrown.is_in_play, THROW_TIMEOUT_SECONDS)

	assert_true(joined, "the ball joins the rally as it flies past mid-court")
	assert_gte(thrown.global_position.x, _court.global_position.x, "and no sooner")
	assert_eq(BallManager.get_placement(ball_key), Placement.Location.ON_COURT)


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
		VenueTestHelpers.own_upgrades([BallKit.KIT_SIZE_UPGRADE] as Array[StringName])

		_venue = await VenueTestHelpers.open_venue(self)
		_court = VenueTestHelpers.find_in_venue(_venue, "Court")
		_kit = VenueTestHelpers.find_in_venue(_venue, "BallKit")

	func after_each() -> void:
		await get_tree().process_frame

	func test_drag_ball_and_drop_it_on_kit_slot() -> void:
		var live_ball: Ball = _put_ball_in_play_on_screen("ball_alpha")
		var ball_key: String = live_ball.ball_key

		await InputTestHelpers.drag_ball(self, live_ball, _slot_screen_position())

		assert_eq(BallManager.get_placement(ball_key), Placement.Location.IN_KIT)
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
		assert_eq(BallManager.get_placement(kitted_key), Placement.Location.IN_KIT)

		await InputTestHelpers.release_at(self, _court_screen_position())

		assert_not_null(BallTracker.get_ball_for_key(ball_key), "the ball lands on the court")
		assert_eq(BallManager.get_placement(ball_key), Placement.Location.ON_COURT)

	func test_take_ball_from_kit_and_drop_it_on_court() -> void:
		var ball_key: String = await _drag_ball_into_slot("ball_alpha")

		await InputTestHelpers.drag(self, _slot_screen_position(), _court_screen_position())

		assert_not_null(BallTracker.get_ball_for_key(ball_key), "the ball is on the court")
		assert_eq(BallManager.get_placement(ball_key), Placement.Location.ON_COURT)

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
