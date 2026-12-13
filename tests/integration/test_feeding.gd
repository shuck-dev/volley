extends GutTest

const COURT_OFFSET: Vector2 = Vector2(50, -25)
const SERVE_INTERVAL_SECONDS: float = 0.05
const SERVE_TIMEOUT_SECONDS: float = 2.0

var _venue: Venue
var _court: Court
var _feeder: Feeder
var _drag: ItemDragController


func before_each() -> void:
	VenueTestHelpers.prepare_world(self, [BallTestHelpers.make_ball_item("ball_alpha")])
	VenueTestHelpers.own_upgrades([UpgradeManager.FEEDER_KEY] as Array[StringName])

	_venue = await VenueTestHelpers.open_venue(self)
	_court = VenueTestHelpers.find_in_venue(_venue, "Court")
	_drag = VenueTestHelpers.find_in_venue(_venue, "ItemDragController")

	var placer: VenueItemPlacer = VenueTestHelpers.find_in_venue(_venue, "VenueItems")

	_feeder = placer.find_placed(UpgradeManager.FEEDER_KEY)

	# The dial counts a minute down at its first notch, so the test sets the serve due soon after a load.
	_feeder.serve_timer.stop()

	await get_tree().process_frame


func after_each() -> void:
	await get_tree().process_frame


func test_drag_ball_and_drop_it_on_feeder() -> void:
	var ball_key: String = await _drag_ball_into_hopper()

	assert_eq(BallManager.get_placement(ball_key), Placement.Location.IN_FEEDER)
	assert_null(BallTracker.get_ball_for_key(ball_key), "the ball leaves the court")


func test_press_hopper_and_pick_up_top_ball() -> void:
	var bottom_key: String = await _drag_ball_into_hopper()
	var top_key: String = await _drag_ball_into_hopper()
	var picked_up: Array[String] = []

	_drag.pickup_started.connect(func(ball_key: String) -> void: picked_up.append(ball_key))

	await InputTestHelpers.press_at(self, _hopper_screen_position())

	assert_eq(picked_up, [top_key])
	assert_ne(top_key, bottom_key)

	await _put_held_ball_back()


func test_hold_hopper_ball_through_countdown_and_drop_it_on_court() -> void:
	var ball_key: String = await _drag_ball_into_hopper()

	await InputTestHelpers.press_at(self, _hopper_screen_position())

	_feeder.serve_timer.start(SERVE_INTERVAL_SECONDS)

	await wait_for_signal(_feeder.serve_timer.timeout, SERVE_TIMEOUT_SECONDS)

	await get_tree().process_frame

	assert_eq(BallTracker.count_balls_in_play(), 0, "the held ball is not served")

	await InputTestHelpers.release_at(self, _court_screen_position())

	assert_not_null(BallTracker.get_ball_for_key(ball_key), "the held ball lands on the court")
	assert_eq(BallTracker.count_balls_in_play(), 1)


func test_load_ball_and_wait_for_serve() -> void:
	var ball_key: String = await _drag_ball_into_hopper()

	_feeder.serve_timer.start(SERVE_INTERVAL_SECONDS)

	var served: bool = await wait_until(
		func() -> bool: return BallTracker.get_ball_for_key(ball_key) != null, SERVE_TIMEOUT_SECONDS
	)

	assert_true(served, "the feeder serves its ball onto the court")
	assert_eq(BallManager.get_placement(ball_key), Placement.Location.ON_COURT)


func test_take_ball_from_hopper_and_drop_it_on_court() -> void:
	var ball_key: String = await _drag_ball_into_hopper()

	await InputTestHelpers.press_at(self, _hopper_screen_position())

	await InputTestHelpers.release_at(self, _court_screen_position())

	assert_eq(BallManager.get_placement(ball_key), Placement.Location.ON_COURT)
	assert_not_null(BallTracker.get_ball_for_key(ball_key))
	assert_eq(BallManager.get_balls_in(Placement.Location.IN_FEEDER).size(), 0)


func test_take_ball_from_hopper_and_drop_it_back_on_feeder() -> void:
	var ball_key: String = await _drag_ball_into_hopper()

	await InputTestHelpers.press_at(self, _hopper_screen_position())

	await InputTestHelpers.release_at(self, _hopper_screen_position())

	assert_eq(BallManager.get_balls_in(Placement.Location.IN_FEEDER), [ball_key])
	assert_null(BallTracker.get_ball_for_key(ball_key))


func test_lift_ball_from_overfull_feeder_and_put_it_back() -> void:
	var loaded_keys: Array[String] = []
	var picked_up: Array[String] = []

	for _index in _feeder.capacity() + 1:
		var ball_key: String = BallManager.take("ball_alpha")

		loaded_keys.append(ball_key)
		BallManager.load_into_feeder(ball_key)

	_drag.pickup_started.connect(func(ball_key: String) -> void: picked_up.append(ball_key))

	await InputTestHelpers.press_at(self, _hopper_screen_position())

	assert_eq(picked_up, [loaded_keys[_feeder.capacity() - 1]], "the drawn top ball lifts")

	await InputTestHelpers.release_at(self, _hopper_screen_position())

	assert_eq(BallManager.get_balls_in(Placement.Location.IN_FEEDER).size(), _feeder.capacity() + 1)


# A ball still held when the test ends would be dropped after the autoloads are restored.
func _put_held_ball_back() -> void:
	await InputTestHelpers.release_at(self, _hopper_screen_position())


# A ball the player owns, served onto the court and dragged into the hopper.
func _drag_ball_into_hopper() -> String:
	var live_ball: Ball = BallTestHelpers.put_ball_in_play("ball_alpha", _court.global_position)
	var ball_key: String = live_ball.ball_key

	await InputTestHelpers.drag_ball(self, live_ball, _hopper_screen_position())

	return ball_key


func _court_screen_position() -> Vector2:
	return InputTestHelpers.screen_position_of(self, _court.global_position + COURT_OFFSET)


func _hopper_screen_position() -> Vector2:
	return InputTestHelpers.screen_position_of(self, _feeder.hopper_grab.global_position)
