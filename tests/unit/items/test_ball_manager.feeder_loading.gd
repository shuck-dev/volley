extends GutTest


func before_each() -> void:
	BallTestHelpers.use_autoloads(self, [BallTestHelpers.make_ball_item("ball_alpha")])


func test_an_owned_ball_is_in_the_feeder_when_it_is_loaded_into_it() -> void:
	var ball_key: String = BallManager.take("ball_alpha")

	assert_true(BallManager.load_into_feeder(ball_key))
	assert_eq(BallManager.get_placement(ball_key), Placement.Location.IN_FEEDER)
	assert_eq(BallManager.get_balls_in(Placement.Location.IN_FEEDER), [ball_key])


func test_the_feeder_refuses_an_unowned_ball() -> void:
	assert_false(BallManager.load_into_feeder("ball_alpha_99"))
	assert_eq(BallManager.get_balls_in(Placement.Location.IN_FEEDER).size(), 0)


func test_get_balls_in_lists_only_balls_at_that_location() -> void:
	var loaded_key: String = BallManager.take("ball_alpha")
	var loose_key: String = BallManager.take("ball_alpha")

	BallManager.load_into_feeder(loaded_key)

	assert_eq(BallManager.get_balls_in(Placement.Location.IN_FEEDER), [loaded_key])
	assert_eq(BallManager.get_balls_in(Placement.Location.LOOSE_IN_VENUE), [loose_key])


func test_get_balls_in_lists_no_feeder_balls_when_nothing_is_loaded() -> void:
	BallManager.take("ball_alpha")

	assert_eq(BallManager.get_balls_in(Placement.Location.IN_FEEDER), [] as Array[String])


func test_a_loaded_ball_stays_in_the_feeder_when_the_save_is_reloaded() -> void:
	var ball_key: String = BallManager.take("ball_alpha")

	BallManager.load_into_feeder(ball_key)

	var saved: Dictionary = JSON.parse_string(JSON.stringify(BallManager._state.to_save_dict()))
	var reloaded := BallState.new()

	reloaded.apply_save_dict(saved)

	BallManager._state = reloaded

	assert_eq(BallManager.get_balls_in(Placement.Location.IN_FEEDER), [ball_key])
	assert_eq(BallManager.get_balls_in(Placement.Location.ON_COURT).size(), 0)
	assert_eq(BallManager.get_balls_in(Placement.Location.LOOSE_IN_VENUE).size(), 0)
