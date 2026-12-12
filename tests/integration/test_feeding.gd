extends GutTest

const FeederScene: PackedScene = preload("res://scenes/entities/feeder.tscn")
const FEEDER_POSITION: Vector2 = Vector2(300, 300)
const HOPPER_OFFSET: Vector2 = Vector2(0, -55)
const HOPPER_GRAB_OFFSET: Vector2 = Vector2(0, -70)
const COURT_POINT: Vector2 = Vector2(50, -25)
const SERVE_INTERVAL_SECONDS: float = 0.05

var _feeder: Feeder
var _drag: ItemDragController


func before_each() -> void:
	_drag = BallTestHelpers.use_drag_world(self, [BallTestHelpers.make_ball_item("ball_alpha")])
	_feeder = FeederScene.instantiate()
	_feeder.position = FEEDER_POSITION

	add_child_autofree(_feeder)

	_feeder.placement_link.setup(_drag, Vector2.ZERO, autofree(VenueItemPlacer.new()))
	_feeder.serve_timer.wait_time = SERVE_INTERVAL_SECONDS
	_feeder.serve_timer.stop()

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


func test_pressing_the_hopper_picks_up_the_top_shown_ball() -> void:
	var bottom_key: String = _load_ball()
	var top_key: String = _load_ball()
	var picked_up: Array[String] = []

	_drag.pickup_started.connect(func(ball_key: String) -> void: picked_up.append(ball_key))

	await InputTestHelpers.press_at(self, _hopper_screen_position())

	assert_eq(picked_up, [top_key])
	assert_ne(top_key, bottom_key)

	await _put_held_ball_back()


func test_a_held_hopper_ball_is_not_served() -> void:
	var ball_key: String = _load_ball()

	await InputTestHelpers.press_at(self, _hopper_screen_position())

	_feeder.serve_timer.start()

	await wait_for_signal(_feeder.serve_timer.timeout, SERVE_INTERVAL_SECONDS * 4)

	await get_tree().process_frame

	assert_null(BallTracker.get_ball_for_key(ball_key))
	assert_eq(BallTracker.count_balls_in_play(), 0)

	await _put_held_ball_back()


func test_a_loaded_ball_is_served_when_the_countdown_ends() -> void:
	var ball_key: String = _load_ball()

	_feeder.serve_timer.start()

	await wait_for_signal(_feeder.serve_timer.timeout, SERVE_INTERVAL_SECONDS * 4)

	await get_tree().process_frame

	assert_not_null(BallTracker.get_ball_for_key(ball_key))
	assert_eq(BallManager.get_placement(ball_key), Placement.Location.ON_COURT)


func test_a_hopper_ball_dropped_on_the_court_comes_into_play_and_leaves_the_feeder() -> void:
	var ball_key: String = _load_ball()

	await InputTestHelpers.press_at(self, _hopper_screen_position())

	await InputTestHelpers.release_at(self, InputTestHelpers.screen_position_of(self, COURT_POINT))

	assert_eq(BallManager.get_placement(ball_key), Placement.Location.ON_COURT)
	assert_not_null(BallTracker.get_ball_for_key(ball_key))
	assert_eq(BallManager.get_balls_in(Placement.Location.IN_FEEDER).size(), 0)


func test_a_hopper_ball_dropped_back_on_the_feeder_stays_loaded() -> void:
	var ball_key: String = _load_ball()

	await InputTestHelpers.press_at(self, _hopper_screen_position())

	await InputTestHelpers.release_at(self, _hopper_screen_position())

	assert_eq(BallManager.get_balls_in(Placement.Location.IN_FEEDER), [ball_key])
	assert_null(BallTracker.get_ball_for_key(ball_key))


func test_pressing_an_empty_hopper_picks_up_nothing() -> void:
	watch_signals(_drag)

	await InputTestHelpers.press_at(self, _hopper_screen_position())

	assert_signal_not_emitted(_drag, "pickup_started")


func test_a_lifted_ball_goes_back_into_the_feeder_when_it_is_over_capacity() -> void:
	for _index in _feeder.capacity() + 1:
		_load_ball()

	await InputTestHelpers.press_at(self, _hopper_screen_position())

	await InputTestHelpers.release_at(self, _hopper_screen_position())

	var loaded_count: int = BallManager.get_balls_in(Placement.Location.IN_FEEDER).size()

	assert_eq(loaded_count, _feeder.capacity() + 1)


# A ball still held when the test ends would be dropped after the autoloads are restored.
func _put_held_ball_back() -> void:
	await InputTestHelpers.release_at(self, _hopper_screen_position())


func _load_ball() -> String:
	var ball_key: String = BallManager.take("ball_alpha")

	BallManager.load_into_feeder(ball_key)

	return ball_key


func _hopper_screen_position() -> Vector2:
	return InputTestHelpers.screen_position_of(self, FEEDER_POSITION + HOPPER_GRAB_OFFSET)
