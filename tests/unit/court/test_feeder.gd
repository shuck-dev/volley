extends GutTest

const FeederScene: PackedScene = preload("res://scenes/entities/feeder.tscn")

var _feeder: Feeder


func before_each() -> void:
	BallTestHelpers.use_autoloads(self, [BallTestHelpers.make_ball_item("ball_alpha")])

	_feeder = FeederScene.instantiate()

	add_child_autofree(_feeder)

	_feeder.serve_timer.stop()


func test_a_short_feeder_serves_its_loaded_ball_into_play() -> void:
	var ball_key: String = BallManager.take("ball_alpha")

	BallManager.load_into_feeder(ball_key)
	_feeder.serve_if_short()

	var served: Ball = BallTracker.get_ball_for_key(ball_key)

	assert_not_null(served)
	assert_eq(BallManager.get_placement(ball_key), Placement.Location.ON_COURT)
	assert_eq(BallTracker.count_balls_in_play(), 1)


func test_an_empty_feeder_serves_nothing() -> void:
	BallManager.take("ball_alpha")

	_feeder.serve_if_short()

	assert_eq(BallTracker.count_balls_in_play(), 0)


func test_a_feeder_serves_nothing_while_enough_balls_are_in_play() -> void:
	var loaded_key: String = BallManager.take("ball_alpha")

	BallManager.load_into_feeder(loaded_key)

	for _index in Feeder.BALLS_IN_PLAY:
		BallTestHelpers.put_ball_in_play("ball_alpha", Vector2.ZERO)

	_feeder.serve_if_short()

	assert_eq(BallManager.get_placement(loaded_key), Placement.Location.IN_FEEDER)
	assert_null(BallTracker.get_ball_for_key(loaded_key))


func test_a_feeder_serves_the_first_loaded_ball_first() -> void:
	var first_key: String = BallManager.take("ball_alpha")
	var second_key: String = BallManager.take("ball_alpha")

	BallManager.load_into_feeder(first_key)
	BallManager.load_into_feeder(second_key)
	_feeder.serve_if_short()

	assert_not_null(BallTracker.get_ball_for_key(first_key))
	assert_eq(BallManager.get_placement(second_key), Placement.Location.IN_FEEDER)


func test_a_feeder_in_a_court_serves_towards_the_court_centre() -> void:
	var court: Node2D = autofree(Node2D.new())
	var ball_key: String = BallManager.take("ball_alpha")

	_feeder.reparent(court)
	add_child(court)

	court.global_position = Vector2(100, 50)
	_feeder.position = Vector2(440, 390)
	BallManager.load_into_feeder(ball_key)
	_feeder.serve_if_short()

	var served: Ball = BallTracker.get_ball_for_key(ball_key)
	var towards_centre: Vector2 = _feeder.serve_point.global_position.direction_to(
		court.global_position
	)

	assert_almost_eq(served.linear_velocity.normalized().dot(towards_centre), 1.0, 0.001)


func test_a_temporary_ball_is_refused() -> void:
	var inside: Vector2 = _feeder.global_position + Vector2(0, -55)
	var temporary := HeldBall.new("goop_ball", null, true)
	var keyed := HeldBall.new(BallManager.take("ball_alpha"), null, false)

	assert_false(_feeder.can_accept(temporary, inside, inside))
	assert_true(_feeder.can_accept(keyed, inside, inside), "precondition: the point is inside")
