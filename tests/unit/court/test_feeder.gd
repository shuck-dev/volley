extends GutTest

const FeederScene: PackedScene = preload("res://scenes/entities/feeder.tscn")

var _feeder: Feeder


func before_each() -> void:
	BallTestHelpers.use_autoloads(self, [BallTestHelpers.make_ball_item("ball_alpha")])

	_feeder = FeederScene.instantiate()

	add_child_autofree(_feeder)

	_feeder.serve_timer.stop()


func test_a_feeder_serves_its_loaded_ball_into_play() -> void:
	var ball_key: String = BallManager.take("ball_alpha")

	BallManager.load_into_feeder(ball_key)
	_feeder.serve_next()

	var served: Ball = BallTracker.get_ball_for_key(ball_key)

	assert_not_null(served)
	assert_eq(BallManager.get_placement(ball_key), Placement.Location.ON_COURT)
	assert_eq(BallTracker.count_balls_in_play(), 1)


func test_an_empty_feeder_serves_nothing() -> void:
	BallManager.take("ball_alpha")

	_feeder.serve_next()

	assert_eq(BallTracker.count_balls_in_play(), 0)


func test_a_feeder_serves_the_first_loaded_ball_first() -> void:
	var first_key: String = BallManager.take("ball_alpha")
	var second_key: String = BallManager.take("ball_alpha")

	BallManager.load_into_feeder(first_key)
	BallManager.load_into_feeder(second_key)
	_feeder.serve_next()

	assert_not_null(BallTracker.get_ball_for_key(first_key))
	assert_eq(BallManager.get_placement(second_key), Placement.Location.IN_FEEDER)


func test_a_feeder_serves_towards_its_aim_point() -> void:
	var aim_point := Vector2(-400, -200)
	var ball_key: String = BallManager.take("ball_alpha")

	_feeder.placement_link.setup(
		autofree(ItemDragController.new()), aim_point, autofree(VenueItemPlacer.new())
	)
	BallManager.load_into_feeder(ball_key)
	_feeder.serve_next()

	var served: Ball = BallTracker.get_ball_for_key(ball_key)
	var towards_aim: Vector2 = _feeder.serve_point.global_position.direction_to(aim_point)

	assert_almost_eq(served.linear_velocity.normalized().dot(towards_aim), 1.0, 0.001)


func test_a_feeder_refuses_a_temporary_ball() -> void:
	var inside: Vector2 = _feeder.global_position + Vector2(0, -55)
	var temporary := HeldBall.new("goop_ball", null, true)
	var keyed := HeldBall.new(BallManager.take("ball_alpha"), null, false)

	assert_false(_feeder.can_accept(temporary, inside, inside))
	assert_true(_feeder.can_accept(keyed, inside, inside), "precondition: the point is inside")


func test_a_fresh_feeder_counts_down_from_its_slowest_interval() -> void:
	assert_eq(_feeder.serve_interval(), _feeder.serve_intervals[0])
	assert_eq(_feeder.serve_timer.wait_time, _feeder.serve_intervals[0])


func test_a_feeder_restarts_its_countdown_at_the_next_interval_when_its_knob_turns_up() -> void:
	_feeder.knob.turn_up()

	assert_eq(_feeder.serve_interval(), _feeder.serve_intervals[1])
	assert_eq(_feeder.serve_timer.wait_time, _feeder.serve_intervals[1])
	assert_false(_feeder.serve_timer.is_stopped())


func test_the_knob_has_a_notch_for_each_interval() -> void:
	assert_eq(_feeder.knob.highest_notch, _feeder.serve_intervals.size())


func test_feeder_refuses_ball_when_full() -> void:
	var inside: Vector2 = _feeder.global_position + Vector2(0, -55)

	for _index in _feeder.starting_capacity:
		BallManager.load_into_feeder(BallManager.take("ball_alpha"))

	var another := HeldBall.new(BallManager.take("ball_alpha"), null, false)

	assert_false(_feeder.can_accept(another, inside, inside))


func test_feeder_accepts_one_more_tube_when_a_capacity_level_is_owned() -> void:
	var inside: Vector2 = _feeder.global_position + Vector2(0, -55)

	SaveManager.upgrades.levels[UpgradeManager.FEEDER_CAPACITY_KEY] = 1

	for _index in _feeder.starting_capacity:
		BallManager.load_into_feeder(BallManager.take("ball_alpha"))

	var another := HeldBall.new(BallManager.take("ball_alpha"), null, false)

	assert_eq(_feeder.capacity(), _feeder.starting_capacity + _feeder.balls_per_tube)
	assert_true(_feeder.can_accept(another, inside, inside), "the fourth ball fits a second tube")


func test_feeder_holds_one_more_tube_for_each_capacity_level() -> void:
	SaveManager.upgrades.levels[UpgradeManager.FEEDER_CAPACITY_KEY] = 2

	assert_eq(_feeder.capacity(), _feeder.starting_capacity + 2 * _feeder.balls_per_tube)


func test_hopper_grab_area_widens_by_a_tube_for_each_capacity_level() -> void:
	var grab_shape := _feeder.hopper_grab.collision_shape.shape as RectangleShape2D
	var one_tube_width: float = grab_shape.size.x

	SaveManager.upgrades.levels[UpgradeManager.FEEDER_CAPACITY_KEY] = 2

	UpgradeManager.upgrade_level_changed.emit(UpgradeManager.FEEDER_CAPACITY_KEY, 2)

	assert_eq(grab_shape.size.x, one_tube_width * 3)


func test_the_chassis_ends_move_out_with_the_body() -> void:
	var serve_left: float = _feeder.serve_point.position.x
	var dial_right: float = _feeder.dial_inset.dial_point.position.x
	var inset_left: float = _feeder.dial_inset.rest_position().x

	SaveManager.upgrades.levels[UpgradeManager.FEEDER_CAPACITY_KEY] = 2

	UpgradeManager.upgrade_level_changed.emit(UpgradeManager.FEEDER_CAPACITY_KEY, 2)

	var bay: float = 2.0 * _feeder.tube_width

	assert_almost_eq(_feeder.serve_point.position.x, serve_left - bay * 0.5, 0.01)
	assert_almost_eq(_feeder.dial_inset.dial_point.position.x, dial_right + bay * 0.5, 0.01)
	assert_almost_eq(_feeder.dial_inset.rest_position().x, inset_left + bay * 0.5, 0.01)
